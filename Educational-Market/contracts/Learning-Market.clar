;; Educational Content Marketplace Smart Contract
;; A decentralized platform enabling educators to publish digital learning materials
;; and receive payments while students gain secure, time-bound access to educational
;; content through automated blockchain-based transactions and access control

(define-constant contract-administrator tx-sender)

;; Error codes for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-ENTRY (err u102))
(define-constant ERR-PERMISSION-DENIED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-INVALID-PRICE (err u105))
(define-constant ERR-CONTENT-UNAVAILABLE (err u106))
(define-constant ERR-INVALID-INPUT (err u107))

;; Platform configuration constants
(define-constant maximum-items-per-educator u100)
(define-constant access-duration-in-blocks u90000)
(define-constant fee-basis-points u10000)
(define-constant maximum-commission-rate u2500)

;; Storage for published educational materials
(define-map educational-materials-registry
  { material-identifier: uint }
  {
    educator-principal: principal,
    material-title: (string-ascii 100),
    material-description: (string-utf8 500),
    cost-in-microstacks: uint,
    subject-category: (string-ascii 50),
    publication-block: uint,
    is-available: bool
  }
)

;; Index mapping educators to their published materials
(define-map educator-materials-mapping
  { educator-principal: principal }
  { material-identifiers: (list 100 uint) }
)

;; Records of student purchases and access grants
(define-map learner-purchase-registry
  { learner-principal: principal, material-identifier: uint }
  { purchase-block-height: uint, expiration-block-height: uint }
)

;; Index mapping students to their acquired materials
(define-map learner-materials-collection
  { learner-principal: principal }
  { purchased-material-ids: (list 100 uint) }
)

;; Platform commission rate in basis points
(define-data-var platform-commission-percentage uint u250)

;; Sequential identifier for materials
(define-data-var next-material-identifier uint u1)

;; Generates the next unique material identifier
(define-private (generate-material-identifier)
  (let
    ((identifier (var-get next-material-identifier)))
    (begin
      (var-set next-material-identifier (+ identifier u1))
      identifier
    )
  )
)

;; Computes platform commission from transaction amount
(define-private (compute-platform-commission (transaction-total uint))
  (/ (* transaction-total (var-get platform-commission-percentage)) fee-basis-points)
)

;; Appends material ID to list with bounds validation
(define-private (append-to-material-list (material-id uint) (existing-list (list 100 uint)))
  (if (>= (len existing-list) u99)
    existing-list
    (unwrap! (as-max-len? (append existing-list material-id) u100) existing-list)
  )
)

;; Ensures title meets length constraints
(define-private (is-valid-title (title-text (string-ascii 100)))
  (and
    (> (len title-text) u0)
    (<= (len title-text) u100)
  )
)

;; Ensures description meets length constraints
(define-private (is-valid-description (description-text (string-utf8 500)))
  (and
    (> (len description-text) u0)
    (<= (len description-text) u500)
  )
)

;; Ensures category meets format constraints
(define-private (is-valid-category (category-text (string-ascii 50)))
  (and
    (> (len category-text) u0)
    (<= (len category-text) u50)
  )
)

;; Validates material identifier is within valid range
(define-private (is-valid-material-id (material-id uint))
  (and
    (> material-id u0)
    (< material-id (var-get next-material-identifier))
  )
)

;; Verifies if learner has purchased specific material
(define-read-only (has-learner-purchased (learner-principal principal) (material-id uint))
  (is-some (map-get? learner-purchase-registry { learner-principal: learner-principal, material-identifier: material-id }))
)

;; Checks if material is active and purchasable
(define-read-only (is-material-available (material-id uint))
  (match (map-get? educational-materials-registry { material-identifier: material-id })
    material-record (get is-available material-record)
    false
  )
)

;; Retrieves complete material details
(define-read-only (get-material-details (material-id uint))
  (map-get? educational-materials-registry { material-identifier: material-id })
)

;; Retrieves all materials by educator
(define-read-only (get-educator-materials (educator-principal principal))
  (map-get? educator-materials-mapping { educator-principal: educator-principal })
)

;; Retrieves all materials owned by learner
(define-read-only (get-learner-collection (learner-principal principal))
  (map-get? learner-materials-collection { learner-principal: learner-principal })
)

;; Retrieves purchase record for specific transaction
(define-read-only (get-access-record (learner-principal principal) (material-id uint))
  (map-get? learner-purchase-registry { learner-principal: learner-principal, material-identifier: material-id })
)

;; Verifies if learner's access is currently valid
(define-read-only (has-valid-access (learner-principal principal) (material-id uint))
  (let
    ((purchase-record (map-get? learner-purchase-registry { learner-principal: learner-principal, material-identifier: material-id })))
    
    (match purchase-record
      access-data (>= (get expiration-block-height access-data) block-height)
      false)
  )
)

;; Publishes new educational material to marketplace
(define-public (publish-educational-material 
                (title-text (string-ascii 100)) 
                (description-text (string-utf8 500)) 
                (price-microstacks uint) 
                (category-text (string-ascii 50)))
  (let
    (
      (material-id (generate-material-identifier))
    )
    ;; Validate all input parameters
    (asserts! (is-valid-title title-text) ERR-INVALID-INPUT)
    (asserts! (is-valid-description description-text) ERR-INVALID-INPUT)
    (asserts! (is-valid-category category-text) ERR-INVALID-INPUT)
    (asserts! (> price-microstacks u0) ERR-INVALID-PRICE)
    
    ;; Store material in registry
    (map-set educational-materials-registry
      { material-identifier: material-id }
      {
        educator-principal: tx-sender,
        material-title: title-text,
        material-description: description-text,
        cost-in-microstacks: price-microstacks,
        subject-category: category-text,
        publication-block: block-height,
        is-available: true
      }
    )
    
    ;; Update educator's material index
    (match (map-get? educator-materials-mapping { educator-principal: tx-sender })
      existing-materials (map-set educator-materials-mapping 
                      { educator-principal: tx-sender }
                      { material-identifiers: (append-to-material-list material-id (get material-identifiers existing-materials)) })
      (map-set educator-materials-mapping
        { educator-principal: tx-sender }
        { material-identifiers: (list material-id) })
    )
    
    (ok material-id)
  )
)

;; Updates existing material details (educator only)
(define-public (modify-material-details 
                (material-id uint) 
                (updated-title (string-ascii 100)) 
                (updated-description (string-utf8 500)) 
                (updated-price uint) 
                (updated-category (string-ascii 50)))
  (let
    ((material-record (map-get? educational-materials-registry { material-identifier: material-id })))
    
    ;; Validate inputs and material existence
    (asserts! (is-valid-material-id material-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-title updated-title) ERR-INVALID-INPUT)
    (asserts! (is-valid-description updated-description) ERR-INVALID-INPUT)
    (asserts! (is-valid-category updated-category) ERR-INVALID-INPUT)
    (asserts! (> updated-price u0) ERR-INVALID-PRICE)
    (asserts! (is-some material-record) ERR-RESOURCE-NOT-FOUND)
    
    (let ((material-data (unwrap-panic material-record)))
      (asserts! (is-eq (get educator-principal material-data) tx-sender) ERR-PERMISSION-DENIED)
      
      ;; Apply updates to material
      (map-set educational-materials-registry
        { material-identifier: material-id }
        {
          educator-principal: (get educator-principal material-data),
          material-title: updated-title,
          material-description: updated-description,
          cost-in-microstacks: updated-price,
          subject-category: updated-category,
          publication-block: (get publication-block material-data),
          is-available: (get is-available material-data)
        })
      
      (ok true)
    )
  )
)

;; Removes material from active marketplace
(define-public (disable-material (material-id uint))
  (let
    ((material-record (map-get? educational-materials-registry { material-identifier: material-id })))
    
    (asserts! (is-valid-material-id material-id) ERR-INVALID-INPUT)
    (asserts! (is-some material-record) ERR-RESOURCE-NOT-FOUND)
    
    (let ((material-data (unwrap-panic material-record)))
      (asserts! (or 
                  (is-eq (get educator-principal material-data) tx-sender)
                  (is-eq tx-sender contract-administrator)
                ) 
                ERR-PERMISSION-DENIED)
      
      ;; Mark material as unavailable
      (map-set educational-materials-registry
        { material-identifier: material-id }
        {
          educator-principal: (get educator-principal material-data),
          material-title: (get material-title material-data),
          material-description: (get material-description material-data),
          cost-in-microstacks: (get cost-in-microstacks material-data),
          subject-category: (get subject-category material-data),
          publication-block: (get publication-block material-data),
          is-available: false
        })
      
      (ok true)
    )
  )
)

;; Processes material purchase with payment distribution
(define-public (purchase-material (material-id uint))
  (let
    (
      (material-record (map-get? educational-materials-registry { material-identifier: material-id }))
    )
    
    (asserts! (is-valid-material-id material-id) ERR-INVALID-INPUT)
    (asserts! (is-some material-record) ERR-RESOURCE-NOT-FOUND)
    
    (let 
      (
        (material-data (unwrap-panic material-record))
      )
      
      (asserts! (get is-available material-data) ERR-CONTENT-UNAVAILABLE)
      
      (let
        (
          (educator-wallet (get educator-principal material-data))
          (full-price (get cost-in-microstacks material-data))
          (platform-cut (compute-platform-commission full-price))
          (educator-payment (- full-price platform-cut))
          (access-expires-at (+ block-height access-duration-in-blocks))
        )
        
        ;; Transfer payment to educator
        (let ((payment-to-educator (stx-transfer? educator-payment tx-sender educator-wallet)))
          (asserts! (is-ok payment-to-educator) ERR-INSUFFICIENT-FUNDS)
          
          ;; Transfer commission to platform
          (let ((payment-to-platform (stx-transfer? platform-cut tx-sender contract-administrator)))
            (asserts! (is-ok payment-to-platform) ERR-INSUFFICIENT-FUNDS)
            
            ;; Record purchase and access rights
            (map-set learner-purchase-registry
              { learner-principal: tx-sender, material-identifier: material-id }
              { purchase-block-height: block-height, expiration-block-height: access-expires-at }
            )
            
            ;; Add to learner's collection
            (match (map-get? learner-materials-collection { learner-principal: tx-sender })
              existing-collection (map-set learner-materials-collection 
                                { learner-principal: tx-sender }
                                { purchased-material-ids: (append-to-material-list material-id (get purchased-material-ids existing-collection)) })
              (map-set learner-materials-collection
                { learner-principal: tx-sender }
                { purchased-material-ids: (list material-id) })
            )
            
            (ok true)
          )
        )
      )
    )
  )
)

;; Extends access period for owned material
(define-public (extend-material-access (material-id uint))
  (let
    (
      (purchase-record (map-get? learner-purchase-registry { learner-principal: tx-sender, material-identifier: material-id }))
      (material-record (map-get? educational-materials-registry { material-identifier: material-id }))
    )
    
    (asserts! (is-valid-material-id material-id) ERR-INVALID-INPUT)
    (asserts! (is-some purchase-record) ERR-RESOURCE-NOT-FOUND)
    (asserts! (is-some material-record) ERR-RESOURCE-NOT-FOUND)
    
    (let 
      (
        (access-data (unwrap-panic purchase-record))
        (material-data (unwrap-panic material-record))
      )
      
      (asserts! (get is-available material-data) ERR-CONTENT-UNAVAILABLE)
      
      (let
        (
          (educator-wallet (get educator-principal material-data))
          (extension-price (get cost-in-microstacks material-data))
          (platform-cut (compute-platform-commission extension-price))
          (educator-payment (- extension-price platform-cut))
          (existing-expiry (get expiration-block-height access-data))
          (extended-expiry (+ existing-expiry access-duration-in-blocks))
        )
        
        ;; Process extension payment to educator
        (let ((payment-to-educator (stx-transfer? educator-payment tx-sender educator-wallet)))
          (asserts! (is-ok payment-to-educator) ERR-INSUFFICIENT-FUNDS)
          
          ;; Process commission for extension
          (let ((payment-to-platform (stx-transfer? platform-cut tx-sender contract-administrator)))
            (asserts! (is-ok payment-to-platform) ERR-INSUFFICIENT-FUNDS)
            
            ;; Update access expiration
            (map-set learner-purchase-registry
              { learner-principal: tx-sender, material-identifier: material-id }
              { 
                purchase-block-height: (get purchase-block-height access-data),
                expiration-block-height: extended-expiry 
              }
            )
            
            (ok true)
          )
        )
      )
    )
  )
)

;; Adjusts platform commission rate (administrator only)
(define-public (update-commission-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-rate maximum-commission-rate) ERR-INVALID-PRICE)
    (var-set platform-commission-percentage new-rate)
    (ok true)
  )
)

;; Withdraws accumulated platform fees (administrator only)
(define-public (withdraw-platform-balance (amount-to-withdraw uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= amount-to-withdraw (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-FUNDS)
    (as-contract (stx-transfer? amount-to-withdraw tx-sender contract-administrator))
  )
)