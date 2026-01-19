;; title: BeanProof
;; version: 1.0.0
;; summary: Coffee bean batch tokenization with oracle-verified fair trade and origin guarantees
;; description: A smart contract that tokenizes coffee bean batches, utilizing oracle data
;;              for verifiable fair trade certification and origin guarantees on the Stacks blockchain.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; Define a non-fungible token for coffee bean batches
(define-non-fungible-token bean-batch uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-BATCH-NOT-FOUND (err u101))
(define-constant ERR-BATCH-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-ORACLE (err u103))
(define-constant ERR-ORACLE-DATA-EXPIRED (err u104))
(define-constant ERR-INVALID-CERTIFICATION (err u105))
(define-constant ERR-BATCH-ALREADY-VERIFIED (err u106))
(define-constant ERR-TRANSFER-FAILED (err u107))
(define-constant ERR-INVALID-PRICE (err u108))
(define-constant ERR-NOT-FOR-SALE (err u109))
(define-constant ERR-INSUFFICIENT-FUNDS (err u110))
(define-constant ERR-INVALID-ORIGIN (err u111))

;; Certification types
(define-constant CERT-FAIR-TRADE u1)
(define-constant CERT-ORGANIC u2)
(define-constant CERT-RAINFOREST u3)
(define-constant CERT-UTZ u4)

;; Oracle data validity period (in blocks, ~24 hours assuming ~10 min blocks)
(define-constant ORACLE-VALIDITY-PERIOD u144)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Batch counter for unique IDs
(define-data-var batch-counter uint u0)

;; Minimum fair trade price in micro-STX per kg
(define-data-var min-fair-trade-price uint u1000000)

;; ============================================
;; DATA MAPS
;; ============================================

;; Authorized oracles that can submit verification data
(define-map authorized-oracles principal bool)

;; Coffee batch metadata
(define-map batch-metadata uint {
    producer: principal,
    origin-country: (string-ascii 64),
    origin-region: (string-ascii 64),
    farm-name: (string-ascii 128),
    variety: (string-ascii 64),
    weight-kg: uint,
    harvest-date: uint,
    created-at: uint
})

;; Oracle verification data for batches
(define-map batch-verification uint {
    oracle: principal,
    fair-trade-verified: bool,
    origin-verified: bool,
    certifications: (list 10 uint),
    price-per-kg: uint,
    verification-block: uint,
    verification-hash: (buff 32)
})

;; Batch sale listings
(define-map batch-listings uint {
    price: uint,
    seller: principal,
    listed-at: uint
})

;; Tracking batch ownership history for supply chain transparency
(define-map batch-ownership-history uint (list 20 {
    owner: principal,
    transferred-at: uint
}))

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if principal is authorized oracle
(define-private (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Check if verification data is still valid
(define-private (is-verification-valid (verification-block uint))
    (<= (- stacks-block-height verification-block) ORACLE-VALIDITY-PERIOD)
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Register a new coffee bean batch
(define-public (register-batch
    (origin-country (string-ascii 64))
    (origin-region (string-ascii 64))
    (farm-name (string-ascii 128))
    (variety (string-ascii 64))
    (weight-kg uint)
    (harvest-date uint))
    (let
        (
            (batch-id (+ (var-get batch-counter) u1))
        )
        ;; Validate inputs
        (asserts! (> (len origin-country) u0) ERR-INVALID-ORIGIN)
        (asserts! (> weight-kg u0) ERR-INVALID-PRICE)

        ;; Mint the NFT
        (try! (nft-mint? bean-batch batch-id tx-sender))

        ;; Store batch metadata
        (map-set batch-metadata batch-id {
            producer: tx-sender,
            origin-country: origin-country,
            origin-region: origin-region,
            farm-name: farm-name,
            variety: variety,
            weight-kg: weight-kg,
            harvest-date: harvest-date,
            created-at: stacks-block-height
        })

        ;; Initialize ownership history
        (map-set batch-ownership-history batch-id (list {
            owner: tx-sender,
            transferred-at: stacks-block-height
        }))

        ;; Increment counter
        (var-set batch-counter batch-id)

        (ok batch-id)
    )
)

;; Oracle submits verification data for a batch
(define-public (submit-verification
    (batch-id uint)
    (fair-trade-verified bool)
    (origin-verified bool)
    (certifications (list 10 uint))
    (price-per-kg uint)
    (verification-hash (buff 32)))
    (begin
        ;; Check oracle authorization
        (asserts! (is-authorized-oracle tx-sender) ERR-INVALID-ORACLE)

        ;; Check batch exists
        (asserts! (is-some (map-get? batch-metadata batch-id)) ERR-BATCH-NOT-FOUND)

        ;; Check fair trade price requirement if claiming fair trade
        (asserts! (or (not fair-trade-verified) (>= price-per-kg (var-get min-fair-trade-price))) ERR-INVALID-PRICE)

        ;; Store verification data
        (map-set batch-verification batch-id {
            oracle: tx-sender,
            fair-trade-verified: fair-trade-verified,
            origin-verified: origin-verified,
            certifications: certifications,
            price-per-kg: price-per-kg,
            verification-block: stacks-block-height,
            verification-hash: verification-hash
        })

        (ok true)
    )
)

;; List a batch for sale
(define-public (list-batch-for-sale (batch-id uint) (price uint))
    (let
        (
            (owner (unwrap! (nft-get-owner? bean-batch batch-id) ERR-BATCH-NOT-FOUND))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender owner) ERR-NOT-AUTHORIZED)

        ;; Check valid price
        (asserts! (> price u0) ERR-INVALID-PRICE)

        ;; Create listing
        (map-set batch-listings batch-id {
            price: price,
            seller: tx-sender,
            listed-at: stacks-block-height
        })

        (ok true)
    )
)

;; Remove batch listing
(define-public (unlist-batch (batch-id uint))
    (let
        (
            (listing (unwrap! (map-get? batch-listings batch-id) ERR-NOT-FOR-SALE))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender (get seller listing)) ERR-NOT-AUTHORIZED)

        ;; Remove listing
        (map-delete batch-listings batch-id)

        (ok true)
    )
)

;; Purchase a listed batch
(define-public (purchase-batch (batch-id uint))
    (let
        (
            (listing (unwrap! (map-get? batch-listings batch-id) ERR-NOT-FOR-SALE))
            (price (get price listing))
            (seller (get seller listing))
            (current-history (default-to (list) (map-get? batch-ownership-history batch-id)))
        )
        ;; Transfer STX to seller
        (try! (stx-transfer? price tx-sender seller))

        ;; Transfer NFT to buyer
        (try! (nft-transfer? bean-batch batch-id seller tx-sender))

        ;; Update ownership history
        (map-set batch-ownership-history batch-id
            (unwrap! (as-max-len? (append current-history {
                owner: tx-sender,
                transferred-at: stacks-block-height
            }) u20) ERR-TRANSFER-FAILED)
        )

        ;; Remove listing
        (map-delete batch-listings batch-id)

        (ok true)
    )
)

;; Transfer batch ownership (without sale)
(define-public (transfer-batch (batch-id uint) (recipient principal))
    (let
        (
            (owner (unwrap! (nft-get-owner? bean-batch batch-id) ERR-BATCH-NOT-FOUND))
            (current-history (default-to (list) (map-get? batch-ownership-history batch-id)))
        )
        ;; Check ownership
        (asserts! (is-eq tx-sender owner) ERR-NOT-AUTHORIZED)

        ;; Transfer NFT
        (try! (nft-transfer? bean-batch batch-id tx-sender recipient))

        ;; Update ownership history
        (map-set batch-ownership-history batch-id
            (unwrap! (as-max-len? (append current-history {
                owner: recipient,
                transferred-at: stacks-block-height
            }) u20) ERR-TRANSFER-FAILED)
        )

        ;; Remove any existing listing
        (map-delete batch-listings batch-id)

        (ok true)
    )
)

;; ============================================
;; ADMIN FUNCTIONS
;; ============================================

;; Add an authorized oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Remove an authorized oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-delete authorized-oracles oracle)
        (ok true)
    )
)

;; Update minimum fair trade price
(define-public (set-min-fair-trade-price (new-price uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-price u0) ERR-INVALID-PRICE)
        (var-set min-fair-trade-price new-price)
        (ok true)
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get batch metadata
(define-read-only (get-batch-metadata (batch-id uint))
    (map-get? batch-metadata batch-id)
)

;; Get batch verification data
(define-read-only (get-batch-verification (batch-id uint))
    (map-get? batch-verification batch-id)
)

;; Get batch listing
(define-read-only (get-batch-listing (batch-id uint))
    (map-get? batch-listings batch-id)
)

;; Get batch ownership history
(define-read-only (get-batch-ownership-history (batch-id uint))
    (map-get? batch-ownership-history batch-id)
)

;; Get batch owner
(define-read-only (get-batch-owner (batch-id uint))
    (nft-get-owner? bean-batch batch-id)
)

;; Check if batch is fair trade verified
(define-read-only (is-fair-trade-verified (batch-id uint))
    (match (map-get? batch-verification batch-id)
        verification (and
            (get fair-trade-verified verification)
            (is-verification-valid (get verification-block verification))
        )
        false
    )
)

;; Check if batch origin is verified
(define-read-only (is-origin-verified (batch-id uint))
    (match (map-get? batch-verification batch-id)
        verification (and
            (get origin-verified verification)
            (is-verification-valid (get verification-block verification))
        )
        false
    )
)

;; Get batch certifications
(define-read-only (get-batch-certifications (batch-id uint))
    (match (map-get? batch-verification batch-id)
        verification (some (get certifications verification))
        none
    )
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (is-authorized-oracle oracle)
)

;; Get total batches registered
(define-read-only (get-total-batches)
    (var-get batch-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Get minimum fair trade price
(define-read-only (get-min-fair-trade-price)
    (var-get min-fair-trade-price)
)

;; Get full batch details (metadata + verification + listing)
(define-read-only (get-full-batch-details (batch-id uint))
    (let
        (
            (metadata (map-get? batch-metadata batch-id))
            (verification (map-get? batch-verification batch-id))
            (listing (map-get? batch-listings batch-id))
            (owner (nft-get-owner? bean-batch batch-id))
        )
        (if (is-some metadata)
            (some {
                metadata: metadata,
                verification: verification,
                listing: listing,
                owner: owner,
                fair-trade-valid: (is-fair-trade-verified batch-id),
                origin-valid: (is-origin-verified batch-id)
            })
            none
        )
    )
)
