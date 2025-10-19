;; title: eco-validator
;; version: 1.0.0
;; summary: Decentralized validation of carbon offset project claims
;; description: This contract coordinates validators to verify carbon offset projects,
;;              allowing project submissions, validator registration, and consensus-based validation

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-validated (err u105))
(define-constant err-not-validator (err u106))
(define-constant err-insufficient-validators (err u107))
(define-constant err-project-not-pending (err u108))

;; Minimum validators required for consensus
(define-constant min-validators-for-consensus u3)

;; data vars
(define-data-var project-nonce uint u0)
(define-data-var validator-count uint u0)

;; data maps
;; Projects submitted for validation
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    carbon-credits: uint,
    description: (string-utf8 500),
    status: (string-ascii 20), ;; "pending", "approved", "rejected"
    approvals: uint,
    rejections: uint,
    submitted-at: uint
  }
)

;; Registered validators
(define-map validators
  { validator: principal }
  {
    active: bool,
    validations-count: uint,
    registered-at: uint
  }
)

;; Track which validators have voted on which projects
(define-map validations
  { project-id: uint, validator: principal }
  {
    vote: bool, ;; true = approve, false = reject
    validated-at: uint
  }
)

;; public functions

;; Register as a validator (in production, this might require staking or authorization)
(define-public (register-validator)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? validators { validator: caller })) err-already-exists)
    (map-set validators
      { validator: caller }
      {
        active: true,
        validations-count: u0,
        registered-at: stacks-block-height
      }
    )
    (var-set validator-count (+ (var-get validator-count) u1))
    (ok true)
  )
)

;; Deactivate a validator (only contract owner)
(define-public (deactivate-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? validators { validator: validator })
      validator-data
        (begin
          (map-set validators
            { validator: validator }
            (merge validator-data { active: false })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Submit a carbon offset project for validation
(define-public (submit-project (name (string-ascii 100)) (carbon-credits uint) (description (string-utf8 500)))
  (let
    (
      (project-id (var-get project-nonce))
    )
    (asserts! (> carbon-credits u0) err-invalid-amount)
    (map-set projects
      { project-id: project-id }
      {
        owner: tx-sender,
        name: name,
        carbon-credits: carbon-credits,
        description: description,
        status: "pending",
        approvals: u0,
        rejections: u0,
        submitted-at: stacks-block-height
      }
    )
    (var-set project-nonce (+ project-id u1))
    (ok project-id)
  )
)

;; Validate a project (approve or reject)
(define-public (validate-project (project-id uint) (approve bool))
  (let
    (
      (caller tx-sender)
      (validator-data (unwrap! (map-get? validators { validator: caller }) err-not-validator))
    )
    ;; Check validator is active
    (asserts! (get active validator-data) err-not-validator)

    ;; Check project exists
    (match (map-get? projects { project-id: project-id })
      project
        (begin
          ;; Check project is still pending
          (asserts! (is-eq (get status project) "pending") err-project-not-pending)

          ;; Check validator hasn't already validated this project
          (asserts! (is-none (map-get? validations { project-id: project-id, validator: caller }))
                    err-already-validated)

          ;; Record the validation
          (map-set validations
            { project-id: project-id, validator: caller }
            {
              vote: approve,
              validated-at: stacks-block-height
            }
          )

          ;; Update validator's validation count
          (map-set validators
            { validator: caller }
            (merge validator-data { validations-count: (+ (get validations-count validator-data) u1) })
          )

          ;; Update project approval/rejection counts
          (let
            (
              (new-approvals (if approve (+ (get approvals project) u1) (get approvals project)))
              (new-rejections (if approve (get rejections project) (+ (get rejections project) u1)))
            )
            (map-set projects
              { project-id: project-id }
              (merge project {
                approvals: new-approvals,
                rejections: new-rejections
              })
            )

            ;; Check if consensus is reached
            (try! (check-and-finalize-project project-id new-approvals new-rejections))
            (ok true)
          )
        )
      err-not-found
    )
  )
)

;; Check if a project has reached consensus and finalize its status
(define-private (check-and-finalize-project (project-id uint) (approvals uint) (rejections uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (if (>= approvals min-validators-for-consensus)
      ;; Project approved
      (begin
        (map-set projects
          { project-id: project-id }
          (merge project { status: "approved" })
        )
        (ok "approved")
      )
      (if (>= rejections min-validators-for-consensus)
        ;; Project rejected
        (begin
          (map-set projects
            { project-id: project-id }
            (merge project { status: "rejected" })
          )
          (ok "rejected")
        )
        ;; Not enough votes yet
        (ok "pending")
      )
    )
  )
)

;; read only functions

;; Get project details
(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

;; Get validator details
(define-read-only (get-validator (validator principal))
  (map-get? validators { validator: validator })
)

;; Check if a validator has voted on a project
(define-read-only (get-validation (project-id uint) (validator principal))
  (map-get? validations { project-id: project-id, validator: validator })
)

;; Get current project nonce (next project ID)
(define-read-only (get-project-nonce)
  (ok (var-get project-nonce))
)

;; Get total validator count
(define-read-only (get-validator-count)
  (ok (var-get validator-count))
)

;; Check if principal is an active validator
(define-read-only (is-active-validator (validator principal))
  (match (map-get? validators { validator: validator })
    validator-data (ok (get active validator-data))
    (ok false)
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
