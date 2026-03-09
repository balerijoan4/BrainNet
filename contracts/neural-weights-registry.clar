;; BrainNet Neural Weights Registry
;; A comprehensive system for registering, verifying, and managing neural network models on the blockchain
;; Provides cryptographic integrity verification, access control, and model metadata management

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_MODEL_NOT_FOUND (err u404))
(define-constant ERR_INVALID_MODEL_ID (err u400))
(define-constant ERR_MODEL_EXISTS (err u409))
(define-constant ERR_ACCESS_DENIED (err u403))
(define-constant ERR_INVALID_HASH (err u422))
(define-constant ERR_INVALID_ACCESS_LEVEL (err u423))
(define-constant ERR_VERSION_NOT_FOUND (err u424))
(define-constant ERR_INVALID_PARAMETERS (err u425))

;; Access levels
(define-constant ACCESS_PUBLIC u1)
(define-constant ACCESS_PRIVATE u2)
(define-constant ACCESS_RESTRICTED u3)

;; Maximum string lengths
(define-constant MAX_MODEL_NAME_LENGTH u100)
(define-constant MAX_DESCRIPTION_LENGTH u500)
(define-constant MAX_ARCHITECTURE_LENGTH u50)
(define-constant MAX_LICENSE_LENGTH u200)

;; Data Variables
(define-data-var next-model-id uint u1)
(define-data-var total-models uint u0)
(define-data-var contract-version uint u1)

;; Model Registry - Core model information
(define-map models
  { model-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    weight-hash: (buff 32),
    architecture-type: (string-ascii 50),
    creation-height: uint,
    last-updated: uint,
    access-level: uint,
    version-count: uint,
    is-active: bool
  }
)

;; Model Metadata - Extended information
(define-map model-metadata
  { model-id: uint }
  {
    training-epochs: uint,
    dataset-size: uint,
    accuracy-score: uint, ;; Stored as percentage * 100 (e.g., 9500 = 95.00%)
    model-size-bytes: uint,
    license-terms: (string-ascii 200),
    parameters-count: uint,
    framework: (string-ascii 50)
  }
)

;; Model Versions - Track model evolution
(define-map model-versions
  { model-id: uint, version: uint }
  {
    weight-hash: (buff 32),
    description: (string-ascii 200),
    created-at: uint,
    performance-delta: int, ;; Change in accuracy from previous version
    size-bytes: uint
  }
)

;; Access Control - User permissions for private/restricted models
(define-map model-access
  { model-id: uint, user: principal }
  { 
    can-view: bool,
    can-download: bool,
    granted-at: uint,
    granted-by: principal
  }
)

;; Model Statistics - Usage and performance tracking
(define-map model-stats
  { model-id: uint }
  {
    view-count: uint,
    download-count: uint,
    rating-sum: uint,
    rating-count: uint,
    last-accessed: uint
  }
)

;; User Model Index - Track models owned by each user
(define-map user-models
  { user: principal }
  { model-ids: (list 50 uint) }
)

;; Model Tags - For categorization and search
(define-map model-tags
  { model-id: uint }
  { tags: (list 10 (string-ascii 20)) }
)

;; Private Functions

;; Validate model name length
(define-private (is-valid-name (name (string-ascii 100)))
  (and 
    (> (len name) u0)
    (<= (len name) MAX_MODEL_NAME_LENGTH)
  )
)

;; Validate description length
(define-private (is-valid-description (description (string-ascii 500)))
  (<= (len description) MAX_DESCRIPTION_LENGTH)
)

;; Validate architecture type
(define-private (is-valid-architecture (arch-type (string-ascii 50)))
  (and
    (> (len arch-type) u0)
    (<= (len arch-type) MAX_ARCHITECTURE_LENGTH)
  )
)

;; Validate access level
(define-private (is-valid-access-level (level uint))
  (or 
    (is-eq level ACCESS_PUBLIC)
    (is-eq level ACCESS_PRIVATE)
    (is-eq level ACCESS_RESTRICTED)
  )
)

;; Check if user has access to view model
(define-private (can-user-view-model (model-id uint) (user principal))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) false))
    (access-level (get access-level model))
    (owner (get owner model))
  )
    (if (is-eq access-level ACCESS_PUBLIC)
      true
      (if (is-eq user owner)
        true
        (match (map-get? model-access { model-id: model-id, user: user })
          access-info (get can-view access-info)
          false
        )
      )
    )
  )
)

;; Generate next model ID
(define-private (get-next-model-id)
  (let (
    (current-id (var-get next-model-id))
  )
    (var-set next-model-id (+ current-id u1))
    current-id
  )
)

;; Update user model index
(define-private (add-to-user-models (user principal) (model-id uint))
  (let (
    (current-models (default-to { model-ids: (list) } (map-get? user-models { user: user })))
    (model-ids (get model-ids current-models))
  )
    (map-set user-models
      { user: user }
      { model-ids: (unwrap! (as-max-len? (append model-ids model-id) u50) false) }
    )
  )
)

;; Increment model statistics
(define-private (increment-view-count (model-id uint))
  (let (
    (current-stats (default-to 
      { view-count: u0, download-count: u0, rating-sum: u0, rating-count: u0, last-accessed: u0 }
      (map-get? model-stats { model-id: model-id })
    ))
  )
    (map-set model-stats
      { model-id: model-id }
      (merge current-stats 
        { 
          view-count: (+ (get view-count current-stats) u1),
          last-accessed: stacks-block-height
        }
      )
    )
  )
)

;; Public Functions

;; Register a new neural network model
(define-public (register-model 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (weight-hash (buff 32))
  (architecture-type (string-ascii 50))
  (access-level uint)
)
  (let (
    (model-id (get-next-model-id))
    (creator tx-sender)
  )
    ;; Validate inputs
    (asserts! (is-valid-name name) ERR_INVALID_PARAMETERS)
    (asserts! (is-valid-description description) ERR_INVALID_PARAMETERS)
    (asserts! (is-valid-architecture architecture-type) ERR_INVALID_PARAMETERS)
    (asserts! (is-valid-access-level access-level) ERR_INVALID_ACCESS_LEVEL)
    (asserts! (> (len weight-hash) u0) ERR_INVALID_HASH)
    
    ;; Create model entry
    (map-set models
      { model-id: model-id }
      {
        owner: creator,
        name: name,
        description: description,
        weight-hash: weight-hash,
        architecture-type: architecture-type,
        creation-height: stacks-block-height,
        last-updated: stacks-block-height,
        access-level: access-level,
        version-count: u1,
        is-active: true
      }
    )
    
    ;; Initialize model statistics
    (map-set model-stats
      { model-id: model-id }
      {
        view-count: u0,
        download-count: u0,
        rating-sum: u0,
        rating-count: u0,
        last-accessed: stacks-block-height
      }
    )
    
    ;; Create initial version
    (map-set model-versions
      { model-id: model-id, version: u1 }
      {
        weight-hash: weight-hash,
        description: "Initial version",
        created-at: stacks-block-height,
        performance-delta: 0,
        size-bytes: u0
      }
    )
    
    ;; Update user model index
    (add-to-user-models creator model-id)
    
    ;; Update total models count
    (var-set total-models (+ (var-get total-models) u1))
    
    (ok model-id)
  )
)

;; Verify model integrity by checking weight hash
(define-public (verify-model-integrity (model-id uint) (provided-hash (buff 32)))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Check if user can view this model
    (asserts! (can-user-view-model model-id tx-sender) ERR_ACCESS_DENIED)
    
    ;; Increment view count
    (increment-view-count model-id)
    
    ;; Compare hashes
    (ok (is-eq (get weight-hash model) provided-hash))
  )
)

;; Get complete model details (if user has access)
(define-read-only (get-model-details (model-id uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Check access permissions
    (asserts! (can-user-view-model model-id tx-sender) ERR_ACCESS_DENIED)
    
    (ok {
      model: model,
      metadata: (map-get? model-metadata { model-id: model-id }),
      stats: (map-get? model-stats { model-id: model-id }),
      tags: (map-get? model-tags { model-id: model-id })
    })
  )
)

;; Update model metadata (owner only)
(define-public (update-model-metadata
  (model-id uint)
  (training-epochs uint)
  (dataset-size uint)
  (accuracy-score uint)
  (model-size-bytes uint)
  (license-terms (string-ascii 200))
  (parameters-count uint)
  (framework (string-ascii 50))
)
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Only owner can update metadata
    (asserts! (is-eq tx-sender (get owner model)) ERR_UNAUTHORIZED)
    
    ;; Update metadata
    (map-set model-metadata
      { model-id: model-id }
      {
        training-epochs: training-epochs,
        dataset-size: dataset-size,
        accuracy-score: accuracy-score,
        model-size-bytes: model-size-bytes,
        license-terms: license-terms,
        parameters-count: parameters-count,
        framework: framework
      }
    )
    
    ;; Update last-updated timestamp
    (map-set models
      { model-id: model-id }
      (merge model { last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Add new version of existing model
(define-public (add-model-version
  (model-id uint)
  (weight-hash (buff 32))
  (description (string-ascii 200))
  (performance-delta int)
  (size-bytes uint)
)
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
    (current-version-count (get version-count model))
    (new-version (+ current-version-count u1))
  )
    ;; Only owner can add versions
    (asserts! (is-eq tx-sender (get owner model)) ERR_UNAUTHORIZED)
    
    ;; Create new version entry
    (map-set model-versions
      { model-id: model-id, version: new-version }
      {
        weight-hash: weight-hash,
        description: description,
        created-at: stacks-block-height,
        performance-delta: performance-delta,
        size-bytes: size-bytes
      }
    )
    
    ;; Update model with new version count and latest hash
    (map-set models
      { model-id: model-id }
      (merge model 
        {
          weight-hash: weight-hash,
          version-count: new-version,
          last-updated: stacks-block-height
        }
      )
    )
    
    (ok new-version)
  )
)

;; Set model access level (owner only)
(define-public (set-model-access (model-id uint) (new-access-level uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Only owner can change access level
    (asserts! (is-eq tx-sender (get owner model)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-access-level new-access-level) ERR_INVALID_ACCESS_LEVEL)
    
    ;; Update access level
    (map-set models
      { model-id: model-id }
      (merge model { access-level: new-access-level, last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Grant access to specific user for private/restricted models
(define-public (grant-access
  (model-id uint)
  (user principal)
  (can-view bool)
  (can-download bool)
)
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Only owner can grant access
    (asserts! (is-eq tx-sender (get owner model)) ERR_UNAUTHORIZED)
    
    ;; Set access permissions
    (map-set model-access
      { model-id: model-id, user: user }
      {
        can-view: can-view,
        can-download: can-download,
        granted-at: stacks-block-height,
        granted-by: tx-sender
      }
    )
    
    (ok true)
  )
)

;; Revoke user access (owner only)
(define-public (revoke-access (model-id uint) (user principal))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Only owner can revoke access
    (asserts! (is-eq tx-sender (get owner model)) ERR_UNAUTHORIZED)
    
    ;; Remove access permissions
    (map-delete model-access { model-id: model-id, user: user })
    
    (ok true)
  )
)

;; Get models owned by a user
(define-read-only (get-user-models (user principal))
  (match (map-get? user-models { user: user })
    user-data (ok (get model-ids user-data))
    (ok (list))
  )
)

;; Check model ownership
(define-read-only (check-model-ownership (model-id uint) (user principal))
  (match (map-get? models { model-id: model-id })
    model (ok (is-eq (get owner model) user))
    ERR_MODEL_NOT_FOUND
  )
)

;; Get model statistics
(define-read-only (get-model-stats (model-id uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Check if user can view this model
    (asserts! (can-user-view-model model-id tx-sender) ERR_ACCESS_DENIED)
    
    (ok (map-get? model-stats { model-id: model-id }))
  )
)

;; Get model version details
(define-read-only (get-model-version (model-id uint) (version uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Check access permissions
    (asserts! (can-user-view-model model-id tx-sender) ERR_ACCESS_DENIED)
    
    (match (map-get? model-versions { model-id: model-id, version: version })
      version-data (ok version-data)
      ERR_VERSION_NOT_FOUND
    )
  )
)

;; Set model tags for categorization
(define-public (set-model-tags (model-id uint) (tags (list 10 (string-ascii 20))))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
  )
    ;; Only owner can set tags
    (asserts! (is-eq tx-sender (get owner model)) ERR_UNAUTHORIZED)
    
    ;; Set tags
    (map-set model-tags
      { model-id: model-id }
      { tags: tags }
    )
    
    (ok true)
  )
)

;; Rate a model (1-100 scale)
(define-public (rate-model (model-id uint) (rating uint))
  (let (
    (model (unwrap! (map-get? models { model-id: model-id }) ERR_MODEL_NOT_FOUND))
    (current-stats (default-to 
      { view-count: u0, download-count: u0, rating-sum: u0, rating-count: u0, last-accessed: u0 }
      (map-get? model-stats { model-id: model-id })
    ))
  )
    ;; Check access and validate rating
    (asserts! (can-user-view-model model-id tx-sender) ERR_ACCESS_DENIED)
    (asserts! (and (>= rating u1) (<= rating u100)) ERR_INVALID_PARAMETERS)
    
    ;; Update rating statistics
    (map-set model-stats
      { model-id: model-id }
      (merge current-stats
        {
          rating-sum: (+ (get rating-sum current-stats) rating),
          rating-count: (+ (get rating-count current-stats) u1)
        }
      )
    )
    
    (ok true)
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-models: (var-get total-models),
    next-model-id: (var-get next-model-id),
    contract-version: (var-get contract-version),
    contract-owner: CONTRACT_OWNER
  })
)
