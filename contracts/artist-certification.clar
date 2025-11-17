;; CertArt - On-Chain Artist Certification System
;; A decentralized platform for verifying art school credentials and professional certifications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-institution-inactive (err u104))
(define-constant err-invalid-credential (err u105))
(define-constant err-already-revoked (err u106))
(define-constant err-invalid-gpa (err u107))
(define-constant err-invalid-date (err u108))
(define-constant err-not-issuer (err u109))

;; Data Variables
(define-data-var institution-nonce uint u0)
(define-data-var credential-nonce uint u0)
(define-data-var total-institutions uint u0)
(define-data-var total-credentials uint u0)
(define-data-var total-active-credentials uint u0)

;; Data Maps

;; Institution Registry
;; Stores all registered art schools and educational institutions
(define-map institutions
  { institution-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    accreditation-number: (string-ascii 50),
    admin-address: principal,
    is-active: bool,
    registration-block: uint,
    total-credentials-issued: uint,
    institution-type: (string-ascii 50)
  }
)

;; Maps institution admin address to institution ID for quick lookup
(define-map institution-by-admin
  { admin: principal }
  { institution-id: uint }
)

;; Credential Storage
;; Stores all issued credentials with complete details
(define-map credentials
  { credential-id: uint }
  {
    recipient: principal,
    institution-id: uint,
    credential-type: (string-ascii 50),
    major: (string-ascii 100),
    graduation-date: uint,
    issue-date: uint,
    gpa: uint,
    is-revoked: bool,
    revocation-reason: (optional (string-ascii 200)),
    revocation-block: (optional uint),
    metadata-uri: (optional (string-ascii 256))
  }
)

;; Maps recipient address to their credential IDs
(define-map recipient-credentials
  { recipient: principal, index: uint }
  { credential-id: uint }
)

;; Tracks total credentials per recipient
(define-map recipient-credential-count
  { recipient: principal }
  { count: uint }
)

;; Maps credential hash to credential ID to prevent duplicates
(define-map credential-hash-registry
  { credential-hash: (buff 32) }
  { credential-id: uint }
)

;; Institution statistics tracking
(define-map institution-stats
  { institution-id: uint }
  {
    active-credentials: uint,
    revoked-credentials: uint,
    last-issued-block: uint
  }
)

;; Read-Only Functions

;; Get institution details by ID
(define-read-only (get-institution (institution-id uint))
  (map-get? institutions { institution-id: institution-id })
)

;; Get institution ID by admin address
(define-read-only (get-institution-by-admin (admin principal))
  (map-get? institution-by-admin { admin: admin })
)

;; Check if institution is active
(define-read-only (is-institution-active (institution-id uint))
  (match (map-get? institutions { institution-id: institution-id })
    institution (ok (get is-active institution))
    err-not-found
  )
)

;; Get credential details by ID
(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

;; Get credential by recipient and index
(define-read-only (get-recipient-credential (recipient principal) (index uint))
  (match (map-get? recipient-credentials { recipient: recipient, index: index })
    entry (map-get? credentials { credential-id: (get credential-id entry) })
    none
  )
)

;; Get total credentials for a recipient
(define-read-only (get-recipient-credential-count (recipient principal))
  (default-to u0
    (get count (map-get? recipient-credential-count { recipient: recipient }))
  )
)

;; Get institution statistics
(define-read-only (get-institution-stats (institution-id uint))
  (map-get? institution-stats { institution-id: institution-id })
)

;; Verify credential validity
(define-read-only (verify-credential (credential-id uint))
  (match (map-get? credentials { credential-id: credential-id })
    credential
      (ok {
        is-valid: (not (get is-revoked credential)),
        recipient: (get recipient credential),
        institution-id: (get institution-id credential),
        credential-type: (get credential-type credential),
        major: (get major credential),
        graduation-date: (get graduation-date credential),
        is-revoked: (get is-revoked credential)
      })
    err-not-found
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-institutions: (var-get total-institutions),
    total-credentials: (var-get total-credentials),
    total-active-credentials: (var-get total-active-credentials),
    institution-nonce: (var-get institution-nonce),
    credential-nonce: (var-get credential-nonce)
  })
)

;; Check if address is contract owner
(define-read-only (is-contract-owner (address principal))
  (ok (is-eq address contract-owner))
)

;; Private Functions

;; Generate credential hash for duplicate detection
(define-private (generate-credential-hash 
  (recipient principal)
  (institution-id uint)
  (credential-type (string-ascii 50))
  (graduation-date uint)
)
  (sha256 (concat
    (concat
      (unwrap-panic (to-consensus-buff? recipient))
      (unwrap-panic (to-consensus-buff? institution-id))
    )
    (concat
      (unwrap-panic (to-consensus-buff? credential-type))
      (unwrap-panic (to-consensus-buff? graduation-date))
    )
  ))
)

;; Update institution statistics
(define-private (update-institution-stats-on-issue (institution-id uint) (current-block uint))
  (let
    (
      (current-stats (default-to
        { active-credentials: u0, revoked-credentials: u0, last-issued-block: u0 }
        (map-get? institution-stats { institution-id: institution-id })
      ))
    )
    (map-set institution-stats
      { institution-id: institution-id }
      {
        active-credentials: (+ (get active-credentials current-stats) u1),
        revoked-credentials: (get revoked-credentials current-stats),
        last-issued-block: current-block
      }
    )
  )
)

;; Update institution statistics on revocation
(define-private (update-institution-stats-on-revoke (institution-id uint))
  (let
    (
      (current-stats (default-to
        { active-credentials: u0, revoked-credentials: u0, last-issued-block: u0 }
        (map-get? institution-stats { institution-id: institution-id })
      ))
    )
    (map-set institution-stats
      { institution-id: institution-id }
      {
        active-credentials: (- (get active-credentials current-stats) u1),
        revoked-credentials: (+ (get revoked-credentials current-stats) u1),
        last-issued-block: (get last-issued-block current-stats)
      }
    )
  )
)

;; Public Functions

;; Register a new institution (only contract owner)
(define-public (register-institution
  (name (string-ascii 100))
  (location (string-ascii 100))
  (accreditation-number (string-ascii 50))
  (admin-address principal)
  (institution-type (string-ascii 50))
)
  (let
    (
      (new-id (+ (var-get institution-nonce) u1))
      (current-block burn-block-height)
    )
    ;; Check if caller is contract owner
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Check if admin already has an institution
    (asserts! (is-none (map-get? institution-by-admin { admin: admin-address })) err-already-exists)
    
    ;; Create institution
    (map-set institutions
      { institution-id: new-id }
      {
        name: name,
        location: location,
        accreditation-number: accreditation-number,
        admin-address: admin-address,
        is-active: true,
        registration-block: current-block,
        total-credentials-issued: u0,
        institution-type: institution-type
      }
    )
    
    ;; Map admin to institution
    (map-set institution-by-admin
      { admin: admin-address }
      { institution-id: new-id }
    )
    
    ;; Initialize stats
    (map-set institution-stats
      { institution-id: new-id }
      {
        active-credentials: u0,
        revoked-credentials: u0,
        last-issued-block: u0
      }
    )
    
    ;; Update counters
    (var-set institution-nonce new-id)
    (var-set total-institutions (+ (var-get total-institutions) u1))
    
    (ok new-id)
  )
)

;; Toggle institution active status (only contract owner)
(define-public (toggle-institution-status (institution-id uint))
  (let
    (
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
    )
    ;; Check if caller is contract owner
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update status
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { is-active: (not (get is-active institution)) })
    )
    
    (ok (not (get is-active institution)))
  )
)

;; Issue a credential to a recipient (only active institution admin)
(define-public (issue-credential
  (recipient principal)
  (credential-type (string-ascii 50))
  (major (string-ascii 100))
  (graduation-date uint)
  (gpa uint)
  (metadata-uri (optional (string-ascii 256)))
)
  (let
    (
      (institution-lookup (unwrap! (map-get? institution-by-admin { admin: tx-sender }) err-unauthorized))
      (institution-id (get institution-id institution-lookup))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
      (new-credential-id (+ (var-get credential-nonce) u1))
      (credential-hash (generate-credential-hash recipient institution-id credential-type graduation-date))
      (recipient-count (get-recipient-credential-count recipient))
      (current-block burn-block-height)
    )
    ;; Validate institution is active
    (asserts! (get is-active institution) err-institution-inactive)
    
    ;; Validate GPA (0-400 for 0.00-4.00)
    (asserts! (<= gpa u400) err-invalid-gpa)
    
    ;; Validate graduation date is not in future
    (asserts! (<= graduation-date current-block) err-invalid-date)
    
    ;; Check for duplicate credentials
    (asserts! (is-none (map-get? credential-hash-registry { credential-hash: credential-hash })) err-already-exists)
    
    ;; Create credential
    (map-set credentials
      { credential-id: new-credential-id }
      {
        recipient: recipient,
        institution-id: institution-id,
        credential-type: credential-type,
        major: major,
        graduation-date: graduation-date,
        issue-date: current-block,
        gpa: gpa,
        is-revoked: false,
        revocation-reason: none,
        revocation-block: none,
        metadata-uri: metadata-uri
      }
    )
    
    ;; Register credential hash
    (map-set credential-hash-registry
      { credential-hash: credential-hash }
      { credential-id: new-credential-id }
    )
    
    ;; Add to recipient's credentials
    (map-set recipient-credentials
      { recipient: recipient, index: recipient-count }
      { credential-id: new-credential-id }
    )
    
    ;; Update recipient credential count
    (map-set recipient-credential-count
      { recipient: recipient }
      { count: (+ recipient-count u1) }
    )
    
    ;; Update institution total
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { total-credentials-issued: (+ (get total-credentials-issued institution) u1) })
    )
    
    ;; Update statistics
    (update-institution-stats-on-issue institution-id current-block)
    
    ;; Update global counters
    (var-set credential-nonce new-credential-id)
    (var-set total-credentials (+ (var-get total-credentials) u1))
    (var-set total-active-credentials (+ (var-get total-active-credentials) u1))
    
    (ok new-credential-id)
  )
)

;; Revoke a credential (only issuing institution or contract owner)
(define-public (revoke-credential
  (credential-id uint)
  (reason (string-ascii 200))
)
  (let
    (
      (credential (unwrap! (map-get? credentials { credential-id: credential-id }) err-not-found))
      (institution-id (get institution-id credential))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
      (current-block burn-block-height)
    )
    ;; Check authorization (institution admin or contract owner)
    (asserts! 
      (or
        (is-eq tx-sender (get admin-address institution))
        (is-eq tx-sender contract-owner)
      )
      err-not-issuer
    )
    
    ;; Check if already revoked
    (asserts! (not (get is-revoked credential)) err-already-revoked)
    
    ;; Revoke credential
    (map-set credentials
      { credential-id: credential-id }
      (merge credential {
        is-revoked: true,
        revocation-reason: (some reason),
        revocation-block: (some current-block)
      })
    )
    
    ;; Update statistics
    (update-institution-stats-on-revoke institution-id)
    
    ;; Update global counter
    (var-set total-active-credentials (- (var-get total-active-credentials) u1))
    
    (ok true)
  )
)

;; Update institution information (only institution admin)
(define-public (update-institution-info
  (name (string-ascii 100))
  (location (string-ascii 100))
  (institution-type (string-ascii 50))
)
  (let
    (
      (institution-lookup (unwrap! (map-get? institution-by-admin { admin: tx-sender }) err-unauthorized))
      (institution-id (get institution-id institution-lookup))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
    )
    ;; Update institution
    (map-set institutions
      { institution-id: institution-id }
      (merge institution {
        name: name,
        location: location,
        institution-type: institution-type
      })
    )
    
    (ok true)
  )
)

