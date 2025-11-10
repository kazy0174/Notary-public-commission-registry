;; title: notary-registry-manager
;; version: 1.0.0
;; summary: Notary public commission registry and management system
;; description: Manages notary commission applications, bond verification,
;;              complaint investigations, and commission renewals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-bond (err u105))
(define-constant err-expired (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-pending-complaint (err u108))

;; Commission status constants
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-suspended u3)
(define-constant status-revoked u4)
(define-constant status-expired u5)
(define-constant status-renewed u6)

;; Complaint status constants
(define-constant complaint-filed u1)
(define-constant complaint-under-investigation u2)
(define-constant complaint-resolved u3)
(define-constant complaint-dismissed u4)
(define-constant complaint-substantiated u5)

;; Minimum bond amount (in micro-STX)
(define-constant minimum-bond-amount u10000000000)

;; Data Variables
(define-data-var application-id-nonce uint u0)
(define-data-var notary-id-nonce uint u0)
(define-data-var bond-id-nonce uint u0)
(define-data-var complaint-id-nonce uint u0)
(define-data-var total-active-notaries uint u0)
(define-data-var total-complaints uint u0)

;; Data Maps

;; Applications for notary commission
(define-map applications
  uint
  {
    applicant: principal,
    full-name: (string-ascii 100),
    contact-info: (string-ascii 200),
    county: (string-ascii 50),
    bond-amount: uint,
    status: uint,
    applied-at: uint,
    reviewed-by: (optional principal)
  }
)

;; Notary public registry
(define-map notaries
  uint
  {
    notary-principal: principal,
    full-name: (string-ascii 100),
    county: (string-ascii 50),
    commission-date: uint,
    expiration-date: uint,
    status: uint,
    total-bonds: uint,
    total-complaints: uint,
    last-renewal: (optional uint)
  }
)

;; Principal to notary ID mapping
(define-map principal-to-notary-id
  principal
  uint
)

;; Surety bonds
(define-map bonds
  uint
  {
    notary-id: uint,
    bond-amount: uint,
    surety-company: (string-ascii 100),
    issue-date: uint,
    expiration-date: uint,
    verified: bool,
    active: bool
  }
)

;; Notary bond tracking
(define-map notary-bonds
  { notary-id: uint, bond-index: uint }
  uint
)

;; Complaints against notaries
(define-map complaints
  uint
  {
    notary-id: uint,
    complainant: principal,
    complaint-details: (string-ascii 500),
    evidence-hash: (string-ascii 64),
    filed-at: uint,
    status: uint,
    investigation-notes: (optional (string-ascii 500)),
    outcome: (optional (string-ascii 300)),
    resolved-at: (optional uint)
  }
)

;; Public Functions

;; Apply for notary commission
(define-public (apply-for-commission
    (full-name (string-ascii 100))
    (contact-info (string-ascii 200))
    (county (string-ascii 50))
    (bond-amount uint))
  (let
    (
      (caller tx-sender)
      (new-app-id (+ (var-get application-id-nonce) u1))
    )
    (asserts! (>= bond-amount minimum-bond-amount) err-insufficient-bond)
    (asserts! (is-none (map-get? principal-to-notary-id caller)) err-already-exists)
    
    (map-set applications new-app-id
      {
        applicant: caller,
        full-name: full-name,
        contact-info: contact-info,
        county: county,
        bond-amount: bond-amount,
        status: status-pending,
        applied-at: block-height,
        reviewed-by: none
      }
    )
    (var-set application-id-nonce new-app-id)
    (ok new-app-id)
  )
)

;; Approve commission application
(define-public (approve-commission (application-id uint) (commission-years uint))
  (let
    (
      (app-data (unwrap! (map-get? applications application-id) err-not-found))
      (new-notary-id (+ (var-get notary-id-nonce) u1))
      (expiration (+ block-height (* commission-years u52560)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status app-data) status-pending) err-invalid-status)
    (asserts! (> commission-years u0) err-invalid-amount)
    
    (map-set applications application-id
      (merge app-data { status: status-active, reviewed-by: (some tx-sender) })
    )
    
    (map-set notaries new-notary-id
      {
        notary-principal: (get applicant app-data),
        full-name: (get full-name app-data),
        county: (get county app-data),
        commission-date: block-height,
        expiration-date: expiration,
        status: status-active,
        total-bonds: u0,
        total-complaints: u0,
        last-renewal: none
      }
    )
    
    (map-set principal-to-notary-id (get applicant app-data) new-notary-id)
    (var-set notary-id-nonce new-notary-id)
    (var-set total-active-notaries (+ (var-get total-active-notaries) u1))
    (ok new-notary-id)
  )
)

;; Register surety bond
(define-public (register-bond
    (notary-id uint)
    (bond-amount uint)
    (surety-company (string-ascii 100))
    (expiration-date uint))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
      (new-bond-id (+ (var-get bond-id-nonce) u1))
      (bond-index (get total-bonds notary-data))
    )
    (asserts! (is-eq tx-sender (get notary-principal notary-data)) err-unauthorized)
    (asserts! (>= bond-amount minimum-bond-amount) err-insufficient-bond)
    (asserts! (> expiration-date block-height) err-expired)
    (asserts! (is-eq (get status notary-data) status-active) err-invalid-status)
    
    (map-set bonds new-bond-id
      {
        notary-id: notary-id,
        bond-amount: bond-amount,
        surety-company: surety-company,
        issue-date: block-height,
        expiration-date: expiration-date,
        verified: false,
        active: true
      }
    )
    
    (map-set notary-bonds { notary-id: notary-id, bond-index: bond-index } new-bond-id)
    (map-set notaries notary-id
      (merge notary-data { total-bonds: (+ bond-index u1) })
    )
    (var-set bond-id-nonce new-bond-id)
    (ok new-bond-id)
  )
)

;; Verify bond
(define-public (verify-bond (bond-id uint))
  (let
    (
      (bond-data (unwrap! (map-get? bonds bond-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active bond-data) err-invalid-status)
    (asserts! (>= (get bond-amount bond-data) minimum-bond-amount) err-insufficient-bond)
    (asserts! (> (get expiration-date bond-data) block-height) err-expired)
    
    (map-set bonds bond-id
      (merge bond-data { verified: true })
    )
    (ok true)
  )
)

;; Submit complaint against notary
(define-public (submit-complaint
    (notary-id uint)
    (complaint-details (string-ascii 500))
    (evidence-hash (string-ascii 64)))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
      (new-complaint-id (+ (var-get complaint-id-nonce) u1))
    )
    (asserts! (is-eq (get status notary-data) status-active) err-invalid-status)
    
    (map-set complaints new-complaint-id
      {
        notary-id: notary-id,
        complainant: tx-sender,
        complaint-details: complaint-details,
        evidence-hash: evidence-hash,
        filed-at: block-height,
        status: complaint-filed,
        investigation-notes: none,
        outcome: none,
        resolved-at: none
      }
    )
    
    (map-set notaries notary-id
      (merge notary-data { total-complaints: (+ (get total-complaints notary-data) u1) })
    )
    
    (var-set complaint-id-nonce new-complaint-id)
    (var-set total-complaints (+ (var-get total-complaints) u1))
    (ok new-complaint-id)
  )
)

;; Update complaint status
(define-public (update-complaint-status
    (complaint-id uint)
    (new-status uint)
    (investigation-notes (optional (string-ascii 500)))
    (outcome (optional (string-ascii 300))))
  (let
    (
      (complaint-data (unwrap! (map-get? complaints complaint-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq new-status complaint-under-investigation)
                  (is-eq new-status complaint-resolved)
                  (is-eq new-status complaint-dismissed)
                  (is-eq new-status complaint-substantiated)) err-invalid-status)
    
    (if (or (is-eq new-status complaint-resolved)
            (is-eq new-status complaint-dismissed)
            (is-eq new-status complaint-substantiated))
      (map-set complaints complaint-id
        (merge complaint-data
          {
            status: new-status,
            investigation-notes: investigation-notes,
            outcome: outcome,
            resolved-at: (some block-height)
          }
        )
      )
      (map-set complaints complaint-id
        (merge complaint-data
          {
            status: new-status,
            investigation-notes: investigation-notes
          }
        )
      )
    )
    (ok true)
  )
)

;; Renew commission
(define-public (renew-commission (notary-id uint) (renewal-years uint))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
      (new-expiration (+ (get expiration-date notary-data) (* renewal-years u52560)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq (get status notary-data) status-active)
                  (is-eq (get status notary-data) status-expired)) err-invalid-status)
    (asserts! (> renewal-years u0) err-invalid-amount)
    
    (map-set notaries notary-id
      (merge notary-data
        {
          expiration-date: new-expiration,
          status: status-active,
          last-renewal: (some block-height)
        }
      )
    )
    (ok new-expiration)
  )
)

;; Suspend notary commission
(define-public (suspend-notary (notary-id uint) (reason (string-ascii 300)))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status notary-data) status-active) err-invalid-status)
    
    (map-set notaries notary-id
      (merge notary-data { status: status-suspended })
    )
    (var-set total-active-notaries (- (var-get total-active-notaries) u1))
    (ok true)
  )
)

;; Revoke notary commission
(define-public (revoke-commission (notary-id uint) (reason (string-ascii 300)))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq (get status notary-data) status-active)
                  (is-eq (get status notary-data) status-suspended)) err-invalid-status)
    
    (map-set notaries notary-id
      (merge notary-data { status: status-revoked })
    )
    (if (is-eq (get status notary-data) status-active)
      (var-set total-active-notaries (- (var-get total-active-notaries) u1))
      true
    )
    (ok true)
  )
)

;; Reinstate suspended commission
(define-public (reinstate-commission (notary-id uint))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status notary-data) status-suspended) err-invalid-status)
    (asserts! (> (get expiration-date notary-data) block-height) err-expired)
    
    (map-set notaries notary-id
      (merge notary-data { status: status-active })
    )
    (var-set total-active-notaries (+ (var-get total-active-notaries) u1))
    (ok true)
  )
)

;; Mark commission as expired
(define-public (mark-expired (notary-id uint))
  (let
    (
      (notary-data (unwrap! (map-get? notaries notary-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status notary-data) status-active) err-invalid-status)
    (asserts! (<= (get expiration-date notary-data) block-height) err-invalid-status)
    
    (map-set notaries notary-id
      (merge notary-data { status: status-expired })
    )
    (var-set total-active-notaries (- (var-get total-active-notaries) u1))
    (ok true)
  )
)

;; Deactivate bond
(define-public (deactivate-bond (bond-id uint))
  (let
    (
      (bond-data (unwrap! (map-get? bonds bond-id) err-not-found))
      (notary-data (unwrap! (map-get? notaries (get notary-id bond-data)) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq tx-sender (get notary-principal notary-data))) err-unauthorized)
    (asserts! (get active bond-data) err-invalid-status)
    
    (map-set bonds bond-id
      (merge bond-data { active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get application details
(define-read-only (get-application (application-id uint))
  (ok (map-get? applications application-id))
)

;; Get notary details
(define-read-only (get-notary (notary-id uint))
  (ok (map-get? notaries notary-id))
)

;; Get notary by principal
(define-read-only (get-notary-by-principal (notary-principal principal))
  (match (map-get? principal-to-notary-id notary-principal)
    notary-id (ok (map-get? notaries notary-id))
    (ok none)
  )
)

;; Get bond details
(define-read-only (get-bond (bond-id uint))
  (ok (map-get? bonds bond-id))
)

;; Get notary bond by index
(define-read-only (get-notary-bond (notary-id uint) (bond-index uint))
  (match (map-get? notary-bonds { notary-id: notary-id, bond-index: bond-index })
    bond-id (ok (map-get? bonds bond-id))
    (ok none)
  )
)

;; Get complaint details
(define-read-only (get-complaint (complaint-id uint))
  (ok (map-get? complaints complaint-id))
)

;; Check if notary is active
(define-read-only (is-notary-active (notary-id uint))
  (match (map-get? notaries notary-id)
    notary-data
      (ok (and (is-eq (get status notary-data) status-active)
               (> (get expiration-date notary-data) block-height)))
    (ok false)
  )
)

;; Check if bond is valid
(define-read-only (is-bond-valid (bond-id uint))
  (match (map-get? bonds bond-id)
    bond-data
      (ok (and (get verified bond-data)
               (get active bond-data)
               (> (get expiration-date bond-data) block-height)
               (>= (get bond-amount bond-data) minimum-bond-amount)))
    (ok false)
  )
)

;; Get total active notaries
(define-read-only (get-total-active-notaries)
  (ok (var-get total-active-notaries))
)

;; Get total complaints
(define-read-only (get-total-complaints)
  (ok (var-get total-complaints))
)

;; Get application nonce
(define-read-only (get-application-nonce)
  (ok (var-get application-id-nonce))
)

;; Get notary nonce
(define-read-only (get-notary-nonce)
  (ok (var-get notary-id-nonce))
)

;; Get bond nonce
(define-read-only (get-bond-nonce)
  (ok (var-get bond-id-nonce))
)

;; Get complaint nonce
(define-read-only (get-complaint-nonce)
  (ok (var-get complaint-id-nonce))
)

;; Get minimum bond requirement
(define-read-only (get-minimum-bond-amount)
  (ok minimum-bond-amount)
)

