;; PropChain - Decentralized Real Estate Asset Tokenization

;; Error Constants
(define-constant ERR_NO_PERMISSION (err u500))
(define-constant ERR_OWNER_ONLY (err u501))
(define-constant ERR_DUPLICATE_ENTRY (err u502))
(define-constant ERR_ENTRY_NOT_FOUND (err u503))
(define-constant ERR_BAD_INPUT (err u504))
(define-constant ERR_PLATFORM_PAUSED (err u505))
(define-constant ERR_LISTING_QUOTA_EXCEEDED (err u506))

(define-constant PLATFORM_OWNER tx-sender)
(define-constant LISTING_FEE u200)
(define-constant MAX_PROPERTIES_PER_OWNER u300)

;; Global Variables
(define-data-var escrow-holdings uint u0)
(define-data-var property-index uint u0)
(define-data-var transaction-index uint u0)
(define-data-var platform-active bool true)

;; Registry Maps
(define-map property-owners principal
    {
        validated: bool,
        properties-owned: uint,
        owner-rating: uint,
        account-active: bool,
        registered-at: uint,
        recent-transaction: uint,
        total-sales: uint
    }
)

(define-map property-appraisers principal
    {
        appraising: bool,
        appraisal-id: uint,
        expertise-area: (string-ascii 64),
        appraisal-cost: uint,
        appraisals-done: uint,
        appraiser-score: uint
    }
)

(define-map property-listings uint
    {
        owner-principal: principal,
        property-type: (string-ascii 64),
        asking-price: uint,
        square-footage: uint,
        available: bool,
        appraisal-count: uint,
        listed-at: uint,
        construction-year: uint,
        lease-expiry: uint,
        property-info: (string-ascii 256),
        location-details: (string-ascii 128),
        title-verified: bool
    }
)

(define-map sale-transactions uint
    {
        purchaser: principal,
        sale-price: uint,
        transaction-state: (string-ascii 20),
        completed-at: uint,
        deed-hash: (string-ascii 256),
        escrow-agent: (optional principal),
        financing-amount: uint,
        settlement-location: (string-ascii 128)
    }
)

;; Helper Functions
(define-private (verify-owner)
    (is-eq tx-sender PLATFORM_OWNER)
)

(define-private (validate-price (price uint))
    (>= price LISTING_FEE)
)

(define-private (validate-area (area uint))
    (and (> area u0) (<= area u100000))
)

(define-private (validate-type (prop-type (string-ascii 64)))
    (let ((type-len (len prop-type)))
        (and (> type-len u0) (<= type-len u64))
    )
)

(define-private (calculate-fee (price uint))
    (/ (* price u200) u10000)
)

;; Read-Only Functions
(define-read-only (get-owner-profile (addr principal))
    (map-get? property-owners addr)
)

(define-read-only (get-appraiser-profile (addr principal))
    (map-get? property-appraisers addr)
)

(define-read-only (get-property-listing (id uint))
    (map-get? property-listings id)
)

(define-read-only (get-transaction (id uint))
    (map-get? sale-transactions id)
)

(define-read-only (get-escrow-balance)
    (var-get escrow-holdings)
)

(define-read-only (platform-status)
    (var-get platform-active)
)

;; Public Functions
(define-public (register-owner)
    (let ((current (map-get? property-owners tx-sender)))
    (asserts! (var-get platform-active) ERR_PLATFORM_PAUSED)
    (asserts! (is-none current) ERR_DUPLICATE_ENTRY)
    (map-set property-owners tx-sender
        {
            validated: true,
            properties-owned: u0,
            owner-rating: u100,
            account-active: true,
            registered-at: block-height,
            recent-transaction: block-height,
            total-sales: u0
        }
    )
    (ok true))
)

(define-public (register-appraiser (expertise (string-ascii 64)))
    (let ((current (map-get? property-appraisers tx-sender)))
    (asserts! (var-get platform-active) ERR_PLATFORM_PAUSED)
    (asserts! (is-none current) ERR_DUPLICATE_ENTRY)
    (map-set property-appraisers tx-sender
        {
            appraising: false,
            appraisal-id: u0,
            expertise-area: expertise,
            appraisal-cost: u0,
            appraisals-done: u0,
            appraiser-score: u300
        }
    )
    (ok true))
)

(define-public (toggle-platform (status bool))
    (begin
        (asserts! (verify-owner) ERR_OWNER_ONLY)
        (var-set platform-active status)
        (ok true)
    )
)