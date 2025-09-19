;; layer2-instrument
;; 
;; A blockchain-based Layer 2 instrument for transparent agricultural yield tracking
;; Built on the Stacks blockchain to provide immutable record-keeping and verifiable 
;; supply chain data with granular access controls.

;; Error Definitions: Standardized error codes for precise error handling
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-RECORD-NOT-FOUND (err u101))
(define-constant ERR-RECORD-EXISTS (err u102))
(define-constant ERR-INVALID-PARAMETERS (err u103))
(define-constant ERR-FIELD-CONSTRAINT (err u104))
(define-constant ERR-PLANTING-CONSTRAINT (err u105))
(define-constant ERR-VERIFICATION-CONSTRAINT (err u106))

;; Data Mapping: Comprehensive storage for agricultural tracking
(define-map agricultural-entities
  { entity-id: uint }
  {
    entity-type: (string-ascii 50),
    owner: principal,
    metadata: (string-ascii 255),
    status: bool
  }
)

(define-map field-registry
  { field-id: uint }
  {
    farmer: principal,
    location: (string-ascii 255),
    size-hectares: uint,
    soil-type: (string-ascii 50),
    registration-timestamp: uint,
    active: bool
  }
)

(define-map cultivation-events
  { event-id: uint }
  {
    field-id: uint,
    farmer: principal,
    crop-type: (string-ascii 100),
    event-timestamp: uint,
    inputs: (string-ascii 255),
    additional-context: (string-ascii 255)
  }
)

(define-map yield-records
  { record-id: uint }
  {
    event-id: uint,
    field-id: uint,
    farmer: principal,
    quantity: uint,
    quality-score: (string-ascii 100),
    record-timestamp: uint,
    verification-status: (string-ascii 20)
  }
)

(define-map access-permissions
  { data-type: (string-ascii 20), record-id: uint, accessor: principal }
  { 
    granted-by: principal,
    granted-timestamp: uint,
    permission-level: (string-ascii 20)
  }
)

;; Sequential ID Management
(define-data-var next-field-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var next-record-id uint u1)

;; Utility Functions for ID Generation and Validation
(define-private (generate-next-id (current-var (string-ascii 20)))
  (let ((next-id 
    (if (is-eq current-var "field") 
      (var-get next-field-id)
      (if (is-eq current-var "event")
        (var-get next-event-id)
        (var-get next-record-id)
      )
    )
  ))
  (if (is-eq current-var "field")
    (var-set next-field-id (+ next-id u1))
    (if (is-eq current-var "event")
      (var-set next-event-id (+ next-id u1))
      (var-set next-record-id (+ next-id u1))
    )
  )
  next-id)
)

(define-private (is-record-owner (record-type (string-ascii 20)) (record-id uint) (caller principal))
  (match (map-get? 
    (if (is-eq record-type "field") field-registry
    (if (is-eq record-type "event") cultivation-events
    yield-records)) 
    { 
      field-id: (if (is-eq record-type "field") record-id record-id),
      event-id: (if (is-eq record-type "event") record-id record-id),
      record-id: (if (is-eq record-type "yield") record-id record-id)
    })
    record-data 
      (is-eq caller 
        (get farmer record-data))
    false
  )
)

;; Farmer and Field Registration
(define-public (register-agricultural-entity 
    (entity-type (string-ascii 50)) 
    (metadata (string-ascii 255)))
  (let ((entity-id (generate-next-id "field"))
        (caller tx-sender))
    (map-set agricultural-entities 
      { entity-id: entity-id }
      {
        entity-type: entity-type,
        owner: caller,
        metadata: metadata,
        status: true
      }
    )
    (ok entity-id)
  )
)

(define-public (register-field 
    (location (string-ascii 255)) 
    (size-hectares uint) 
    (soil-type (string-ascii 50)))
  (let ((field-id (generate-next-id "field"))
        (farmer tx-sender))
    (map-set field-registry
      { field-id: field-id }
      {
        farmer: farmer,
        location: location,
        size-hectares: size-hectares,
        soil-type: soil-type,
        registration-timestamp: block-height,
        active: true
      }
    )
    (ok field-id)
  )
)

;; Event and Yield Tracking
(define-public (record-cultivation-event 
    (field-id uint) 
    (crop-type (string-ascii 100)) 
    (inputs (string-ascii 255)) 
    (additional-context (string-ascii 255)))
  (let ((event-id (generate-next-id "event"))
        (farmer tx-sender))
    (match (map-get? field-registry { field-id: field-id })
      field-data 
        (if (is-eq (get farmer field-data) farmer)
          (begin
            (map-set cultivation-events
              { event-id: event-id }
              {
                field-id: field-id,
                farmer: farmer,
                crop-type: crop-type,
                event-timestamp: block-height,
                inputs: inputs,
                additional-context: additional-context
              }
            )
            (ok event-id)
          )
          ERR-UNAUTHORIZED
        )
      ERR-RECORD-NOT-FOUND
    )
  )
)

(define-public (record-yield 
    (event-id uint) 
    (quantity uint) 
    (quality-score (string-ascii 100)))
  (let ((record-id (generate-next-id "record"))
        (farmer tx-sender))
    (match (map-get? cultivation-events { event-id: event-id })
      event-data 
        (if (is-eq (get farmer event-data) farmer)
          (begin
            (map-set yield-records
              { record-id: record-id }
              {
                event-id: event-id,
                field-id: (get field-id event-data),
                farmer: farmer,
                quantity: quantity,
                quality-score: quality-score,
                record-timestamp: block-height,
                verification-status: "pending"
              }
            )
            (ok record-id)
          )
          ERR-UNAUTHORIZED
        )
      ERR-RECORD-NOT-FOUND
    )
  )
)

;; Access Control Management
(define-public (grant-record-access 
    (record-type (string-ascii 20)) 
    (record-id uint) 
    (accessor principal) 
    (permission-level (string-ascii 20)))
  (let ((granter tx-sender))
    (if (is-record-owner record-type record-id granter)
      (begin
        (map-set access-permissions
          { 
            data-type: record-type, 
            record-id: record-id, 
            accessor: accessor 
          }
          {
            granted-by: granter,
            granted-timestamp: block-height,
            permission-level: permission-level
          }
        )
        (ok true)
      )
      ERR-UNAUTHORIZED
    )
  )
)

;; Read-only Lookup Functions
(define-read-only (get-field-details (field-id uint))
  (map-get? field-registry { field-id: field-id })
)

(define-read-only (get-cultivation-event (event-id uint))
  (map-get? cultivation-events { event-id: event-id })
)

(define-read-only (get-yield-record (record-id uint))
  (map-get? yield-records { record-id: record-id })
)