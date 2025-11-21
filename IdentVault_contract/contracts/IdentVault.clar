;; title: IdentVault
;; version: 1.0.0
;; summary: Digital identity protocol for decentralized verification systems
;; description: A privacy-focused digital identity protocol that provides synthetic exposure
;; to decentralized verification systems, credential adoption, and privacy-tech infrastructure.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-credential (err u104))
(define-constant err-expired-credential (err u105))
(define-constant err-verifier-not-registered (err u106))

;; Data Variables
(define-data-var protocol-enabled bool true)
(define-data-var total-identities uint u0)
(define-data-var total-credentials uint u0)
(define-data-var total-verifiers uint u0)

;; Data Maps

;; Store identity metadata
(define-map identities
    principal
    {
        created-at: uint,
        updated-at: uint,
        credential-count: uint,
        is-active: bool,
        privacy-level: uint  ;; 1: public, 2: semi-private, 3: fully-private
    }
)

;; Store credentials issued to identities
(define-map credentials
    { identity: principal, credential-id: uint }
    {
        issuer: principal,
        credential-type: (string-ascii 50),
        issued-at: uint,
        expires-at: uint,
        is-revoked: bool,
        metadata-hash: (buff 32)  ;; IPFS hash or encrypted data hash
    }
)

;; Track credential issuers/verifiers
(define-map verifiers
    principal
    {
        registered-at: uint,
        is-active: bool,
        verification-count: uint,
        reputation-score: uint  ;; 0-100
    }
)

;; Track verification requests
(define-map verification-requests
    { identity: principal, verifier: principal, request-id: uint }
    {
        requested-at: uint,
        status: (string-ascii 20),  ;; pending, approved, rejected
        credential-id: uint
    }
)

;; Counter for credential IDs per identity
(define-map identity-credential-counter
    principal
    uint
)

;; Counter for verification requests per identity
(define-map identity-verification-counter
    principal
    uint
)

;; Public Functions

;; Create a new digital identity
(define-public (create-identity (privacy-level uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-eq (var-get protocol-enabled) true) (err u107))
        (asserts! (is-none (map-get? identities caller)) err-already-exists)
        (asserts! (and (>= privacy-level u1) (<= privacy-level u3)) (err u108))

        (map-set identities caller {
            created-at: stacks-block-height,
            updated-at: stacks-block-height,
            credential-count: u0,
            is-active: true,
            privacy-level: privacy-level
        })

        (map-set identity-credential-counter caller u0)
        (map-set identity-verification-counter caller u0)
        (var-set total-identities (+ (var-get total-identities) u1))

        (ok true)
    )
)

;; Update identity privacy level
(define-public (update-privacy-level (new-privacy-level uint))
    (let
        (
            (caller tx-sender)
            (identity-data (unwrap! (map-get? identities caller) err-not-found))
        )
        (asserts! (and (>= new-privacy-level u1) (<= new-privacy-level u3)) (err u108))

        (map-set identities caller (merge identity-data {
            updated-at: stacks-block-height,
            privacy-level: new-privacy-level
        }))

        (ok true)
    )
)

;; Register as a verifier/issuer
(define-public (register-verifier)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-eq (var-get protocol-enabled) true) (err u107))
        (asserts! (is-none (map-get? verifiers caller)) err-already-exists)

        (map-set verifiers caller {
            registered-at: stacks-block-height,
            is-active: true,
            verification-count: u0,
            reputation-score: u50  ;; Start with neutral reputation
        })

        (var-set total-verifiers (+ (var-get total-verifiers) u1))

        (ok true)
    )
)

;; Issue a credential to an identity
(define-public (issue-credential
    (recipient principal)
    (credential-type (string-ascii 50))
    (expires-at uint)
    (metadata-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? verifiers caller) err-verifier-not-registered))
            (identity-data (unwrap! (map-get? identities recipient) err-not-found))
            (current-counter (default-to u0 (map-get? identity-credential-counter recipient)))
            (new-credential-id (+ current-counter u1))
        )
        (asserts! (get is-active verifier-data) err-unauthorized)
        (asserts! (get is-active identity-data) err-unauthorized)
        (asserts! (> expires-at stacks-block-height) err-invalid-credential)

        ;; Create the credential
        (map-set credentials
            { identity: recipient, credential-id: new-credential-id }
            {
                issuer: caller,
                credential-type: credential-type,
                issued-at: stacks-block-height,
                expires-at: expires-at,
                is-revoked: false,
                metadata-hash: metadata-hash
            }
        )

        ;; Update counters
        (map-set identity-credential-counter recipient new-credential-id)
        (map-set identities recipient (merge identity-data {
            credential-count: (+ (get credential-count identity-data) u1),
            updated-at: stacks-block-height
        }))

        ;; Update verifier stats
        (map-set verifiers caller (merge verifier-data {
            verification-count: (+ (get verification-count verifier-data) u1)
        }))

        (var-set total-credentials (+ (var-get total-credentials) u1))

        (ok new-credential-id)
    )
)

;; Revoke a credential
(define-public (revoke-credential (identity principal) (credential-id uint))
    (let
        (
            (caller tx-sender)
            (credential-data (unwrap! (map-get? credentials { identity: identity, credential-id: credential-id }) err-not-found))
        )
        ;; Only the issuer can revoke
        (asserts! (is-eq caller (get issuer credential-data)) err-unauthorized)
        (asserts! (is-eq (get is-revoked credential-data) false) (err u109))

        (map-set credentials
            { identity: identity, credential-id: credential-id }
            (merge credential-data { is-revoked: true })
        )

        (ok true)
    )
)

;; Request verification from a verifier
(define-public (request-verification (verifier principal) (credential-id uint))
    (let
        (
            (caller tx-sender)
            (verifier-data (unwrap! (map-get? verifiers verifier) err-verifier-not-registered))
            (identity-data (unwrap! (map-get? identities caller) err-not-found))
            (current-counter (default-to u0 (map-get? identity-verification-counter caller)))
            (new-request-id (+ current-counter u1))
        )
        (asserts! (get is-active verifier-data) err-unauthorized)
        (asserts! (get is-active identity-data) err-unauthorized)

        (map-set verification-requests
            { identity: caller, verifier: verifier, request-id: new-request-id }
            {
                requested-at: stacks-block-height,
                status: "pending",
                credential-id: credential-id
            }
        )

        (map-set identity-verification-counter caller new-request-id)

        (ok new-request-id)
    )
)

;; Approve or reject verification request
(define-public (process-verification-request (identity principal) (request-id uint) (approved bool))
    (let
        (
            (caller tx-sender)
            (request-data (unwrap! (map-get? verification-requests { identity: identity, verifier: caller, request-id: request-id }) err-not-found))
            (verifier-data (unwrap! (map-get? verifiers caller) err-verifier-not-registered))
        )
        (asserts! (get is-active verifier-data) err-unauthorized)
        (asserts! (is-eq (get status request-data) "pending") (err u110))

        (map-set verification-requests
            { identity: identity, verifier: caller, request-id: request-id }
            (merge request-data {
                status: (if approved "approved" "rejected")
            })
        )

        (ok true)
    )
)

;; Admin function to toggle protocol
(define-public (toggle-protocol (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-enabled enabled)
        (ok true)
    )
)

;; Admin function to update verifier reputation
(define-public (update-verifier-reputation (verifier principal) (new-score uint))
    (let
        (
            (verifier-data (unwrap! (map-get? verifiers verifier) err-verifier-not-registered))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-score u100) (err u111))

        (map-set verifiers verifier (merge verifier-data {
            reputation-score: new-score
        }))

        (ok true)
    )
)

;; Read-only Functions

;; Get identity information
(define-read-only (get-identity (identity principal))
    (ok (map-get? identities identity))
)

;; Get credential information
(define-read-only (get-credential (identity principal) (credential-id uint))
    (ok (map-get? credentials { identity: identity, credential-id: credential-id }))
)

;; Get verifier information
(define-read-only (get-verifier (verifier principal))
    (ok (map-get? verifiers verifier))
)

;; Get verification request status
(define-read-only (get-verification-request (identity principal) (verifier principal) (request-id uint))
    (ok (map-get? verification-requests { identity: identity, verifier: verifier, request-id: request-id }))
)

;; Check if credential is valid
(define-read-only (is-credential-valid (identity principal) (credential-id uint))
    (match (map-get? credentials { identity: identity, credential-id: credential-id })
        credential-data
        (ok (and
            (not (get is-revoked credential-data))
            (> (get expires-at credential-data) stacks-block-height)
        ))
        (ok false)
    )
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    (ok {
        total-identities: (var-get total-identities),
        total-credentials: (var-get total-credentials),
        total-verifiers: (var-get total-verifiers),
        protocol-enabled: (var-get protocol-enabled)
    })
)

;; Get identity credential count
(define-read-only (get-identity-credential-count (identity principal))
    (ok (default-to u0 (map-get? identity-credential-counter identity)))
)

;; Check if protocol is enabled
(define-read-only (is-protocol-enabled)
    (ok (var-get protocol-enabled))
)
