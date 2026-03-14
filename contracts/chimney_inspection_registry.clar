;; title: chimney_inspection_registry
;; version: 1.0.0
;; summary: Smart contract for Chimney Inspection Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var next-inspection-id uint u0)
(define-data-var total-inspections uint u0)

(define-map chimney-records
  { chimney-id: uint }
  {
    address: (string-ascii 128),
    owner: principal,
    last-inspection-date: uint,
    condition: (string-ascii 20),
    created-at: uint
  }
)

(define-map inspections
  { inspection-id: uint }
  {
    chimney-id: uint,
    inspector: principal,
    inspection-date: uint,
    notes: (string-ascii 256),
    passed: bool,
    next-due-date: uint
  }
)

(define-map inspector-credentials
  { inspector: principal }
  {
    certified: bool,
    license-number: (string-ascii 50),
    active: bool
  }
)

(define-read-only (get-chimney-info (chimney-id uint))
  (ok (map-get? chimney-records { chimney-id: chimney-id }))
)

(define-read-only (get-inspection-history (inspection-id uint))
  (ok (map-get? inspections { inspection-id: inspection-id }))
)

(define-read-only (is-inspector-certified (inspector principal))
  (match (map-get? inspector-credentials { inspector: inspector })
    creds (ok (get active creds))
    (ok false)
  )
)

(define-public (register-chimney
  (chimney-id uint)
  (address (string-ascii 128))
  (condition (string-ascii 20))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? chimney-records { chimney-id: chimney-id })) (err ERR-ALREADY-EXISTS))
    (map-set chimney-records
      { chimney-id: chimney-id }
      {
        address: address,
        owner: tx-sender,
        last-inspection-date: burn-block-height,
        condition: condition,
        created-at: burn-block-height
      }
    )
    (var-set total-inspections (+ (var-get total-inspections) u1))
    (ok chimney-id)
  )
)

(define-public (certify-inspector
  (inspector principal)
  (license-number (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (map-set inspector-credentials
      { inspector: inspector }
      {
        certified: true,
        license-number: license-number,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (submit-inspection
  (inspection-id uint)
  (chimney-id uint)
  (notes (string-ascii 256))
  (passed bool)
  (next-due-date uint)
)
  (begin
    (asserts! (is-some (map-get? chimney-records { chimney-id: chimney-id })) (err ERR-NOT-FOUND))
    (asserts! 
      (match (map-get? inspector-credentials { inspector: tx-sender })
        creds (get active creds)
        false
      )
      (err ERR-UNAUTHORIZED)
    )
    (map-set inspections
      { inspection-id: inspection-id }
      {
        chimney-id: chimney-id,
        inspector: tx-sender,
        inspection-date: burn-block-height,
        notes: notes,
        passed: passed,
        next-due-date: next-due-date
      }
    )
    (ok inspection-id)
  )
)

(define-public (update-chimney-condition
  (chimney-id uint)
  (new-condition (string-ascii 20))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) (err ERR-UNAUTHORIZED))
    (match (map-get? chimney-records { chimney-id: chimney-id })
      record (begin
        (map-set chimney-records
          { chimney-id: chimney-id }
          (merge record { condition: new-condition, last-inspection-date: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
