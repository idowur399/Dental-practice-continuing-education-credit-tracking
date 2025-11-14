;; Dental Practice Continuing Education Credit Tracking System
;; Manages CE course completion, credit hours, and license renewal compliance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-credits (err u104))
(define-constant err-expired-course (err u105))
(define-constant err-insufficient-credits (err u106))
(define-constant err-invalid-license (err u107))
(define-constant err-duplicate-completion (err u108))

;; Data Variables
(define-data-var course-count uint u0)
(define-data-var completion-count uint u0)
(define-data-var licensee-count uint u0)
(define-data-var certificate-count uint u0)
(define-data-var provider-count uint u0)

;; Course Categories
(define-constant category-clinical "clinical")
(define-constant category-practice-mgmt "practice-management")
(define-constant category-ethics "ethics")
(define-constant category-infection-control "infection-control")
(define-constant category-technology "technology")

;; License Types
(define-constant license-general-dentist "general-dentist")
(define-constant license-dental-hygienist "dental-hygienist")
(define-constant license-dental-specialist "dental-specialist")
(define-constant license-dental-assistant "dental-assistant")

;; Course Status
(define-constant status-active "active")
(define-constant status-inactive "inactive")
(define-constant status-expired "expired")
(define-constant status-pending "pending")

;; Data Maps

;; CE Course Registry
(define-map courses
  { course-id: (string-ascii 50) }
  {
    course-name: (string-ascii 200),
    provider-id: (string-ascii 50),
    provider-name: (string-ascii 200),
    credit-hours: uint,
    category: (string-ascii 30),
    delivery-method: (string-ascii 30),
    approval-number: (string-ascii 100),
    approval-date: uint,
    expiration-date: uint,
    cost: uint,
    status: (string-ascii 20),
    registered-by: principal,
    registered-at: uint
  }
)

;; Course Completion Records
(define-map completions
  { completion-id: uint }
  {
    licensee-id: principal,
    course-id: (string-ascii 50),
    completion-date: uint,
    credits-earned: uint,
    category: (string-ascii 30),
    certificate-number: (string-ascii 100),
    instructor-name: (string-ascii 100),
    evaluation-score: uint,
    verified: bool,
    verified-by: (optional principal),
    verification-date: (optional uint),
    notes: (string-ascii 300)
  }
)

;; Dental Professional Licensee Registry
(define-map licensees
  { licensee-id: principal }
  {
    full-name: (string-ascii 100),
    license-type: (string-ascii 30),
    license-number: (string-ascii 50),
    issuing-state: (string-ascii 30),
    initial-issue-date: uint,
    current-expiration-date: uint,
    renewal-cycle-months: uint,
    required-credits: uint,
    specialty: (string-ascii 100),
    practice-name: (string-ascii 200),
    is-active: bool,
    registered-by: principal,
    registered-at: uint
  }
)

;; Credit Summaries by Licensee
(define-map credit-summaries
  { licensee-id: principal, cycle-start: uint }
  {
    clinical-credits: uint,
    practice-mgmt-credits: uint,
    ethics-credits: uint,
    infection-control-credits: uint,
    technology-credits: uint,
    total-credits: uint,
    cycle-end: uint,
    compliance-percentage: uint,
    last-updated: uint
  }
)

;; Digital Certificates
(define-map certificates
  { cert-id: uint }
  {
    licensee-id: principal,
    completion-id: uint,
    course-id: (string-ascii 50),
    issue-date: uint,
    credits-awarded: uint,
    issuing-authority: principal,
    certificate-hash: (string-ascii 100),
    is-valid: bool
  }
)

;; CE Provider Registry
(define-map providers
  { provider-id: (string-ascii 50) }
  {
    provider-name: (string-ascii 200),
    contact-email: (string-ascii 100),
    phone: (string-ascii 20),
    approval-status: (string-ascii 20),
    approval-number: (string-ascii 100),
    accreditation-body: (string-ascii 100),
    courses-offered: uint,
    registered-at: uint,
    is-active: bool
  }
)

;; Completion Lookup (prevent duplicates)
(define-map completion-lookup
  { licensee-id: principal, course-id: (string-ascii 50) }
  { completion-id: uint, completion-date: uint }
)

;; Public Functions

;; Provider Management
(define-public (register-provider
  (provider-id (string-ascii 50))
  (provider-name (string-ascii 200))
  (contact-email (string-ascii 100))
  (phone (string-ascii 20))
  (approval-number (string-ascii 100))
  (accreditation-body (string-ascii 100)))
  (begin
    (asserts! (is-none (map-get? providers { provider-id: provider-id })) err-already-exists)
    (map-set providers
      { provider-id: provider-id }
      {
        provider-name: provider-name,
        contact-email: contact-email,
        phone: phone,
        approval-status: status-active,
        approval-number: approval-number,
        accreditation-body: accreditation-body,
        courses-offered: u0,
        registered-at: block-height,
        is-active: true
      }
    )
    (var-set provider-count (+ (var-get provider-count) u1))
    (ok true)
  )
)

;; Course Management
(define-public (register-course
  (course-id (string-ascii 50))
  (course-name (string-ascii 200))
  (provider-id (string-ascii 50))
  (credit-hours uint)
  (category (string-ascii 30))
  (delivery-method (string-ascii 30))
  (approval-number (string-ascii 100))
  (expiration-date uint)
  (cost uint))
  (let
    (
      (provider-data (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
      (new-course-count (+ (var-get course-count) u1))
    )
    (asserts! (is-none (map-get? courses { course-id: course-id })) err-already-exists)
    (asserts! (> credit-hours u0) err-invalid-credits)
    (map-set courses
      { course-id: course-id }
      {
        course-name: course-name,
        provider-id: provider-id,
        provider-name: (get provider-name provider-data),
        credit-hours: credit-hours,
        category: category,
        delivery-method: delivery-method,
        approval-number: approval-number,
        approval-date: block-height,
        expiration-date: expiration-date,
        cost: cost,
        status: status-active,
        registered-by: tx-sender,
        registered-at: block-height
      }
    )
    (var-set course-count new-course-count)
    (ok new-course-count)
  )
)

(define-public (update-course-status
  (course-id (string-ascii 50))
  (new-status (string-ascii 20)))
  (let
    (
      (course-data (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set courses
      { course-id: course-id }
      (merge course-data { status: new-status })
    )
    (ok true)
  )
)

;; Licensee Management
(define-public (register-licensee
  (licensee-id principal)
  (full-name (string-ascii 100))
  (license-type (string-ascii 30))
  (license-number (string-ascii 50))
  (issuing-state (string-ascii 30))
  (expiration-date uint)
  (renewal-cycle-months uint)
  (required-credits uint)
  (specialty (string-ascii 100))
  (practice-name (string-ascii 200)))
  (begin
    (asserts! (is-none (map-get? licensees { licensee-id: licensee-id })) err-already-exists)
    (map-set licensees
      { licensee-id: licensee-id }
      {
        full-name: full-name,
        license-type: license-type,
        license-number: license-number,
        issuing-state: issuing-state,
        initial-issue-date: block-height,
        current-expiration-date: expiration-date,
        renewal-cycle-months: renewal-cycle-months,
        required-credits: required-credits,
        specialty: specialty,
        practice-name: practice-name,
        is-active: true,
        registered-by: tx-sender,
        registered-at: block-height
      }
    )
    (var-set licensee-count (+ (var-get licensee-count) u1))
    (ok true)
  )
)

(define-public (update-license-expiration
  (licensee-id principal)
  (new-expiration-date uint))
  (let
    (
      (licensee-data (unwrap! (map-get? licensees { licensee-id: licensee-id }) err-not-found))
    )
    (map-set licensees
      { licensee-id: licensee-id }
      (merge licensee-data { current-expiration-date: new-expiration-date })
    )
    (ok true)
  )
)

;; Course Completion Management
(define-public (record-completion
  (licensee-id principal)
  (course-id (string-ascii 50))
  (completion-date uint)
  (certificate-number (string-ascii 100))
  (instructor-name (string-ascii 100))
  (evaluation-score uint))
  (let
    (
      (completion-id (+ (var-get completion-count) u1))
      (course-data (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
      (licensee-data (unwrap! (map-get? licensees { licensee-id: licensee-id }) err-not-found))
    )
    (asserts! (is-none (map-get? completion-lookup { licensee-id: licensee-id, course-id: course-id })) err-duplicate-completion)
    (asserts! (is-eq (get status course-data) status-active) err-expired-course)
    (asserts! (get is-active licensee-data) err-invalid-license)
    (map-set completions
      { completion-id: completion-id }
      {
        licensee-id: licensee-id,
        course-id: course-id,
        completion-date: completion-date,
        credits-earned: (get credit-hours course-data),
        category: (get category course-data),
        certificate-number: certificate-number,
        instructor-name: instructor-name,
        evaluation-score: evaluation-score,
        verified: false,
        verified-by: none,
        verification-date: none,
        notes: ""
      }
    )
    (map-set completion-lookup
      { licensee-id: licensee-id, course-id: course-id }
      { completion-id: completion-id, completion-date: completion-date }
    )
    (var-set completion-count completion-id)
    (ok completion-id)
  )
)

(define-public (verify-completion
  (completion-id uint))
  (let
    (
      (completion-data (unwrap! (map-get? completions { completion-id: completion-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set completions
      { completion-id: completion-id }
      (merge completion-data {
        verified: true,
        verified-by: (some tx-sender),
        verification-date: (some block-height)
      })
    )
    (ok true)
  )
)

;; Certificate Management
(define-public (award-certificate
  (licensee-id principal)
  (completion-id uint)
  (certificate-hash (string-ascii 100)))
  (let
    (
      (cert-id (+ (var-get certificate-count) u1))
      (completion-data (unwrap! (map-get? completions { completion-id: completion-id }) err-not-found))
      (course-id (get course-id completion-data))
      (credits (get credits-earned completion-data))
    )
    (asserts! (is-eq (get licensee-id completion-data) licensee-id) err-unauthorized)
    (asserts! (get verified completion-data) err-unauthorized)
    (map-set certificates
      { cert-id: cert-id }
      {
        licensee-id: licensee-id,
        completion-id: completion-id,
        course-id: course-id,
        issue-date: block-height,
        credits-awarded: credits,
        issuing-authority: tx-sender,
        certificate-hash: certificate-hash,
        is-valid: true
      }
    )
    (var-set certificate-count cert-id)
    (ok cert-id)
  )
)

(define-public (revoke-certificate
  (cert-id uint))
  (let
    (
      (cert-data (unwrap! (map-get? certificates { cert-id: cert-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set certificates
      { cert-id: cert-id }
      (merge cert-data { is-valid: false })
    )
    (ok true)
  )
)

;; Credit Summary Management
(define-public (update-credit-summary
  (licensee-id principal)
  (cycle-start uint)
  (cycle-end uint)
  (clinical uint)
  (practice-mgmt uint)
  (ethics uint)
  (infection-control uint)
  (technology uint))
  (let
    (
      (total (+ (+ (+ (+ clinical practice-mgmt) ethics) infection-control) technology))
      (licensee-data (unwrap! (map-get? licensees { licensee-id: licensee-id }) err-not-found))
      (required (get required-credits licensee-data))
      (compliance (if (>= total required) u100 (/ (* total u100) required)))
    )
    (map-set credit-summaries
      { licensee-id: licensee-id, cycle-start: cycle-start }
      {
        clinical-credits: clinical,
        practice-mgmt-credits: practice-mgmt,
        ethics-credits: ethics,
        infection-control-credits: infection-control,
        technology-credits: technology,
        total-credits: total,
        cycle-end: cycle-end,
        compliance-percentage: compliance,
        last-updated: block-height
      }
    )
    (ok total)
  )
)

;; Compliance Checking
(define-public (check-compliance
  (licensee-id principal)
  (cycle-start uint))
  (let
    (
      (licensee-data (unwrap! (map-get? licensees { licensee-id: licensee-id }) err-not-found))
      (summary (unwrap! (map-get? credit-summaries { licensee-id: licensee-id, cycle-start: cycle-start }) err-not-found))
      (required (get required-credits licensee-data))
      (earned (get total-credits summary))
    )
    (ok (>= earned required))
  )
)

;; Read-only Functions

(define-read-only (get-course-details (course-id (string-ascii 50)))
  (ok (map-get? courses { course-id: course-id }))
)

(define-read-only (get-completion-details (completion-id uint))
  (ok (map-get? completions { completion-id: completion-id }))
)

(define-read-only (get-licensee-info (licensee-id principal))
  (ok (map-get? licensees { licensee-id: licensee-id }))
)

(define-read-only (get-credit-summary (licensee-id principal) (cycle-start uint))
  (ok (map-get? credit-summaries { licensee-id: licensee-id, cycle-start: cycle-start }))
)

(define-read-only (get-certificate (cert-id uint))
  (ok (map-get? certificates { cert-id: cert-id }))
)

(define-read-only (get-provider (provider-id (string-ascii 50)))
  (ok (map-get? providers { provider-id: provider-id }))
)

(define-read-only (get-completion-lookup (licensee-id principal) (course-id (string-ascii 50)))
  (ok (map-get? completion-lookup { licensee-id: licensee-id, course-id: course-id }))
)

(define-read-only (get-course-count)
  (ok (var-get course-count))
)

(define-read-only (get-completion-count)
  (ok (var-get completion-count))
)

(define-read-only (get-licensee-count)
  (ok (var-get licensee-count))
)

(define-read-only (get-certificate-count)
  (ok (var-get certificate-count))
)

(define-read-only (get-provider-count)
  (ok (var-get provider-count))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)


;; title: dental-ce-tracker
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

