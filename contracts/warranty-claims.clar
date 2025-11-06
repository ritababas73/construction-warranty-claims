;; Construction Warranty Claims Smart Contract
;; Manages warranty coverage that activates only after verified project completion

;; Error Constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-PROJECT-NOT-VERIFIED (err u102))
(define-constant ERR-WARRANTY-EXPIRED (err u103))
(define-constant ERR-CLAIM-NOT-FOUND (err u104))
(define-constant ERR-INVALID-STATUS-TRANSITION (err u105))
(define-constant ERR-INSUFFICIENT-COVERAGE (err u106))
(define-constant ERR-PROJECT-ALREADY-VERIFIED (err u107))
(define-constant ERR-INVALID-PARAMETERS (err u108))
(define-constant ERR-CLAIM-ALREADY-EXISTS (err u109))

;; Claim Status Constants
(define-constant STATUS-SUBMITTED u1)
(define-constant STATUS-INVESTIGATING u2)
(define-constant STATUS-APPROVED u3)
(define-constant STATUS-REJECTED u4)
(define-constant STATUS-PAID u5)

;; Data Variables
(define-data-var contract-owner principal tx-sender)
(define-data-var project-nonce uint u0)
(define-data-var claim-nonce uint u0)

;; Data Maps

;; Authorized inspectors who can verify project completion
(define-map inspectors principal bool)

;; Construction projects with warranty details
(define-map projects
    uint
    {
        contractor: principal,
        client: principal,
        warranty-amount: uint,
        warranty-duration-blocks: uint,
        registered-at: uint,
        verified-at: (optional uint),
        is-verified: bool,
        description: (string-ascii 256),
        total-claims-paid: uint
    }
)

;; Warranty claims submitted by clients
(define-map claims
    uint
    {
        project-id: uint,
        claimant: principal,
        issue-description: (string-ascii 512),
        submitted-at: uint,
        status: uint,
        approved-payout: uint,
        updated-at: uint
    }
)

;; Track which projects have which claims
(define-map project-claim-ids
    { project-id: uint, claim-index: uint }
    uint
)

(define-map project-claim-count uint uint)

;; Administrative Functions

;; Initialize the contract with an owner
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (ok true)
    )
)

;; Update contract owner
(define-public (update-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (ok (var-set contract-owner new-owner))
    )
)

;; Set or revoke inspector authorization
(define-public (set-inspector (inspector principal) (authorized bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (ok (map-set inspectors inspector authorized))
    )
)

;; Project Management Functions

;; Register a new construction project with warranty details
(define-public (register-project 
    (client principal)
    (warranty-amount uint)
    (warranty-duration-blocks uint)
    (description (string-ascii 256))
)
    (let
        (
            (project-id (+ (var-get project-nonce) u1))
        )
        (asserts! (> warranty-amount u0) ERR-INVALID-PARAMETERS)
        (asserts! (> warranty-duration-blocks u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)
        
        (map-set projects project-id
            {
                contractor: tx-sender,
                client: client,
                warranty-amount: warranty-amount,
                warranty-duration-blocks: warranty-duration-blocks,
                registered-at: burn-block-height,
                verified-at: none,
                is-verified: false,
                description: description,
                total-claims-paid: u0
            }
        )
        
        (var-set project-nonce project-id)
        (map-set project-claim-count project-id u0)
        (ok project-id)
    )
)

;; Verify project completion (inspector only)
(define-public (verify-completion (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (asserts! (default-to false (map-get? inspectors tx-sender)) ERR-UNAUTHORIZED)
        (asserts! (not (get is-verified project)) ERR-PROJECT-ALREADY-VERIFIED)
        
        (map-set projects project-id
            (merge project {
                is-verified: true,
                verified-at: (some burn-block-height)
            })
        )
        (ok true)
    )
)

;; Warranty Claims Functions

;; Submit a warranty claim
(define-public (submit-claim 
    (project-id uint)
    (issue-description (string-ascii 512))
)
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (claim-id (+ (var-get claim-nonce) u1))
            (claim-count (default-to u0 (map-get? project-claim-count project-id)))
        )
        (asserts! (get is-verified project) ERR-PROJECT-NOT-VERIFIED)
        (asserts! (or 
            (is-eq tx-sender (get client project))
            (is-eq tx-sender (get contractor project))
        ) ERR-UNAUTHORIZED)
        (asserts! (try! (is-warranty-active project-id)) ERR-WARRANTY-EXPIRED)
        (asserts! (> (len issue-description) u0) ERR-INVALID-PARAMETERS)
        
        (map-set claims claim-id
            {
                project-id: project-id,
                claimant: tx-sender,
                issue-description: issue-description,
                submitted-at: burn-block-height,
                status: STATUS-SUBMITTED,
                approved-payout: u0,
                updated-at: burn-block-height
            }
        )
        
        (map-set project-claim-ids { project-id: project-id, claim-index: claim-count } claim-id)
        (map-set project-claim-count project-id (+ claim-count u1))
        (var-set claim-nonce claim-id)
        (ok claim-id)
    )
)

;; Update claim status (inspector or owner only)
(define-public (update-claim-status (claim-id uint) (new-status uint))
    (let
        (
            (claim (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
        )
        (asserts! (or 
            (is-eq tx-sender (var-get contract-owner))
            (default-to false (map-get? inspectors tx-sender))
        ) ERR-UNAUTHORIZED)
        (asserts! (is-valid-status-transition (get status claim) new-status) ERR-INVALID-STATUS-TRANSITION)
        
        (map-set claims claim-id
            (merge claim {
                status: new-status,
                updated-at: burn-block-height
            })
        )
        (ok true)
    )
)

;; Approve claim payout (owner only)
(define-public (approve-claim-payout (claim-id uint) (payout-amount uint))
    (let
        (
            (claim (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
            (project (unwrap! (map-get? projects (get project-id claim)) ERR-PROJECT-NOT-FOUND))
            (remaining-coverage (- (get warranty-amount project) (get total-claims-paid project)))
        )
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status claim) STATUS-APPROVED) ERR-INVALID-STATUS-TRANSITION)
        (asserts! (> payout-amount u0) ERR-INVALID-PARAMETERS)
        (asserts! (<= payout-amount remaining-coverage) ERR-INSUFFICIENT-COVERAGE)
        
        (map-set claims claim-id
            (merge claim {
                approved-payout: payout-amount,
                status: STATUS-PAID,
                updated-at: burn-block-height
            })
        )
        
        (map-set projects (get project-id claim)
            (merge project {
                total-claims-paid: (+ (get total-claims-paid project) payout-amount)
            })
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Check if warranty is currently active for a project
(define-read-only (is-warranty-active (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (verified-at (unwrap! (get verified-at project) ERR-PROJECT-NOT-VERIFIED))
            (expiry-block (+ verified-at (get warranty-duration-blocks project)))
        )
        (ok (and 
            (get is-verified project)
            (<= burn-block-height expiry-block)
        ))
    )
)

;; Get project details
(define-read-only (get-project-details (project-id uint))
    (ok (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
)

;; Get claim details
(define-read-only (get-claim-details (claim-id uint))
    (ok (unwrap! (map-get? claims claim-id) ERR-CLAIM-NOT-FOUND))
)

;; Get total number of claims for a project
(define-read-only (get-project-claim-count (project-id uint))
    (ok (default-to u0 (map-get? project-claim-count project-id)))
)

;; Get claim ID by project and index
(define-read-only (get-claim-id-by-index (project-id uint) (claim-index uint))
    (ok (map-get? project-claim-ids { project-id: project-id, claim-index: claim-index }))
)

;; Get total claims paid for a project
(define-read-only (get-total-claims-paid (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (ok (get total-claims-paid project))
    )
)

;; Get remaining warranty coverage
(define-read-only (get-remaining-coverage (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (ok (- (get warranty-amount project) (get total-claims-paid project)))
    )
)

;; Check if an address is an authorized inspector
(define-read-only (is-inspector (address principal))
    (ok (default-to false (map-get? inspectors address)))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Get current project nonce
(define-read-only (get-project-nonce)
    (ok (var-get project-nonce))
)

;; Get current claim nonce
(define-read-only (get-claim-nonce)
    (ok (var-get claim-nonce))
)

;; Get project status summary
(define-read-only (get-project-status (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (ok {
            is-verified: (get is-verified project),
            warranty-active: (if (get is-verified project)
                (unwrap-panic (is-warranty-active project-id))
                false
            ),
            claims-count: (default-to u0 (map-get? project-claim-count project-id)),
            total-paid: (get total-claims-paid project),
            remaining-coverage: (- (get warranty-amount project) (get total-claims-paid project))
        })
    )
)

;; Check if a claim can be submitted for a project
(define-read-only (can-submit-claim (project-id uint) (caller principal))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        (ok (and
            (get is-verified project)
            (unwrap-panic (is-warranty-active project-id))
            (or 
                (is-eq caller (get client project))
                (is-eq caller (get contractor project))
            )
        ))
    )
)

;; Get warranty expiry block
(define-read-only (get-warranty-expiry-block (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (verified-at (unwrap! (get verified-at project) ERR-PROJECT-NOT-VERIFIED))
        )
        (ok (+ verified-at (get warranty-duration-blocks project)))
    )
)

;; Private Functions

;; Validate status transitions
(define-private (is-valid-status-transition (current-status uint) (new-status uint))
    (or
        (and (is-eq current-status STATUS-SUBMITTED) (is-eq new-status STATUS-INVESTIGATING))
        (and (is-eq current-status STATUS-INVESTIGATING) (is-eq new-status STATUS-APPROVED))
        (and (is-eq current-status STATUS-INVESTIGATING) (is-eq new-status STATUS-REJECTED))
        (and (is-eq current-status STATUS-APPROVED) (is-eq new-status STATUS-PAID))
    )
)

