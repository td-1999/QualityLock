;; QualityLock - Quality Assurance Certification Platform
;; Immutable records of testing results, compliance certificates, and quality standards

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))

;; Data structures for test results
(define-map test-results
  { test-id: uint }
  {
    product-id: (string-ascii 256),
    test-type: (string-ascii 256),
    result: (string-ascii 256),
    timestamp: uint,
    recorded-by: principal
  }
)

;; Data structures for certificates
(define-map certificates
  { cert-id: uint }
  {
    product-id: (string-ascii 256),
    standard: (string-ascii 256),
    issued-at: uint,
    expires-at: uint,
    issued-by: principal,
    status: (string-ascii 32)
  }
)

;; Data structures for quality standards
(define-map quality-standards
  { standard-id: uint }
  {
    name: (string-ascii 256),
    description: (string-ascii 512),
    created-at: uint,
    created-by: principal
  }
)

;; Counters for tracking records
(define-data-var test-counter uint u0)
(define-data-var cert-counter uint u0)
(define-data-var standard-counter uint u0)

;; Record a test result
(define-public (record-test-result (product-id (string-ascii 256)) (test-type (string-ascii 256)) (result (string-ascii 256)))
  ;; Added input validation to eliminate unchecked data warnings
  (let (
    (product-len (len product-id))
    (test-type-len (len test-type))
    (result-len (len result))
    (test-id (var-get test-counter))
  )
    ;; Validate inputs are not empty and within reasonable bounds
    (asserts! (> product-len u0) ERR-INVALID-INPUT)
    (asserts! (> test-type-len u0) ERR-INVALID-INPUT)
    (asserts! (> result-len u0) ERR-INVALID-INPUT)
    (asserts! (<= product-len u256) ERR-INVALID-INPUT)
    (asserts! (<= test-type-len u256) ERR-INVALID-INPUT)
    (asserts! (<= result-len u256) ERR-INVALID-INPUT)

    (map-set test-results
      { test-id: test-id }
      {
        product-id: product-id,
        test-type: test-type,
        result: result,
        timestamp: block-height,
        recorded-by: tx-sender
      }
    )
    (var-set test-counter (+ test-id u1))
    (ok test-id)
  )
)

;; Issue a compliance certificate
(define-public (issue-certificate (product-id (string-ascii 256)) (standard (string-ascii 256)) (validity-period uint))
  ;; Added input validation to eliminate unchecked data warnings
  (if (is-eq tx-sender CONTRACT-OWNER)
    (let (
      (product-len (len product-id))
      (standard-len (len standard))
      (cert-id (var-get cert-counter))
    )
      ;; Validate inputs are not empty and within reasonable bounds
      (asserts! (> product-len u0) ERR-INVALID-INPUT)
      (asserts! (> standard-len u0) ERR-INVALID-INPUT)
      (asserts! (> validity-period u0) ERR-INVALID-INPUT)
      (asserts! (<= product-len u256) ERR-INVALID-INPUT)
      (asserts! (<= standard-len u256) ERR-INVALID-INPUT)
      (asserts! (<= validity-period u1000000) ERR-INVALID-INPUT)

      (map-set certificates
        { cert-id: cert-id }
        {
          product-id: product-id,
          standard: standard,
          issued-at: block-height,
          expires-at: (+ block-height validity-period),
          issued-by: tx-sender,
          status: "active"
        }
      )
      (var-set cert-counter (+ cert-id u1))
      (ok cert-id)
    )
    ERR-UNAUTHORIZED
  )
)

;; Create a quality standard
(define-public (create-quality-standard (name (string-ascii 256)) (description (string-ascii 512)))
  ;; Added input validation to eliminate unchecked data warnings
  (if (is-eq tx-sender CONTRACT-OWNER)
    (let (
      (name-len (len name))
      (desc-len (len description))
      (standard-id (var-get standard-counter))
    )
      ;; Validate inputs are not empty and within reasonable bounds
      (asserts! (> name-len u0) ERR-INVALID-INPUT)
      (asserts! (> desc-len u0) ERR-INVALID-INPUT)
      (asserts! (<= name-len u256) ERR-INVALID-INPUT)
      (asserts! (<= desc-len u512) ERR-INVALID-INPUT)

      (map-set quality-standards
        { standard-id: standard-id }
        {
          name: name,
          description: description,
          created-at: block-height,
          created-by: tx-sender
        }
      )
      (var-set standard-counter (+ standard-id u1))
      (ok standard-id)
    )
    ERR-UNAUTHORIZED
  )
)

;; Revoke a certificate
(define-public (revoke-certificate (cert-id uint))
  ;; Added input validation to eliminate unchecked data warnings
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (asserts! (< cert-id (var-get cert-counter)) ERR-NOT-FOUND)
      (match (map-get? certificates { cert-id: cert-id })
        cert (ok (map-set certificates
          { cert-id: cert-id }
          (merge cert { status: "revoked" })
        ))
        ERR-NOT-FOUND
      )
    )
    ERR-UNAUTHORIZED
  )
)

;; Get test result by ID
(define-read-only (get-test-result (test-id uint))
  (map-get? test-results { test-id: test-id })
)

;; Get certificate by ID
(define-read-only (get-certificate (cert-id uint))
  (map-get? certificates { cert-id: cert-id })
)

;; Get quality standard by ID
(define-read-only (get-quality-standard (standard-id uint))
  (map-get? quality-standards { standard-id: standard-id })
)

;; Get total test results recorded
(define-read-only (get-test-count)
  (ok (var-get test-counter))
)

;; Get total certificates issued
(define-read-only (get-certificate-count)
  (ok (var-get cert-counter))
)

;; Get total quality standards created
(define-read-only (get-standard-count)
  (ok (var-get standard-counter))
)
