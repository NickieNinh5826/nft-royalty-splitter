;; NFT Royalty Distributor Contract
;; Manages royalty percentages and automatically splits payments among stakeholders

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-percentage (err u101))
(define-constant err-stakeholder-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-total-not-hundred (err u106))
(define-constant err-no-stakeholders (err u107))
(define-constant err-transfer-failed (err u108))

;; Data Variables
(define-data-var total-royalties-distributed uint u0)
(define-data-var total-payments-received uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map stakeholders 
  principal 
  {
    percentage: uint,
    total-earned: uint,
    pending-balance: uint,
    active: bool
  }
)

(define-map stakeholder-list uint principal)
(define-data-var stakeholder-count uint u0)

(define-map payment-history
  uint
  {
    amount: uint,
    block-height: uint,
    timestamp: uint
  }
)

(define-data-var payment-count uint u0)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (validate-percentage (percentage uint))
  (and (> percentage u0) (<= percentage u100))
)

(define-private (calculate-share (amount uint) (percentage uint))
  (/ (* amount percentage) u100)
)

;; Public Functions

;; Add a new stakeholder with their royalty percentage
(define-public (add-stakeholder (stakeholder principal) (percentage uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (validate-percentage percentage) err-invalid-percentage)
    (asserts! (is-none (map-get? stakeholders stakeholder)) err-already-exists)
    (asserts! (var-get contract-active) err-owner-only)
    
    (map-set stakeholders stakeholder {
      percentage: percentage,
      total-earned: u0,
      pending-balance: u0,
      active: true
    })
    
    (let ((current-count (var-get stakeholder-count)))
      (map-set stakeholder-list current-count stakeholder)
      (var-set stakeholder-count (+ current-count u1))
    )
    
    (ok true)
  )
)

;; Update stakeholder percentage
(define-public (update-stakeholder-percentage (stakeholder principal) (new-percentage uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (validate-percentage new-percentage) err-invalid-percentage)
    
    (match (map-get? stakeholders stakeholder)
      stakeholder-data
        (begin
          (map-set stakeholders stakeholder
            (merge stakeholder-data { percentage: new-percentage })
          )
          (ok true)
        )
      err-stakeholder-not-found
    )
  )
)

;; Remove stakeholder (set to inactive)
(define-public (deactivate-stakeholder (stakeholder principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    
    (match (map-get? stakeholders stakeholder)
      stakeholder-data
        (begin
          (map-set stakeholders stakeholder
            (merge stakeholder-data { active: false })
          )
          (ok true)
        )
      err-stakeholder-not-found
    )
  )
)

;; Receive royalty payment and credit stakeholders
(define-public (receive-payment (amount uint))
  (let
    (
      (current-payment-count (var-get payment-count))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (var-get contract-active) err-owner-only)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record payment
    (map-set payment-history current-payment-count {
      amount: amount,
      block-height: stacks-block-height,
      timestamp: stacks-block-height
    })
    
    (var-set payment-count (+ current-payment-count u1))
    (var-set total-payments-received (+ (var-get total-payments-received) amount))
    
    (ok true)
  )
)

;; Credit specific stakeholder with their share
(define-public (credit-stakeholder (stakeholder principal) (amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    
    (match (map-get? stakeholders stakeholder)
      stakeholder-data
        (let
          (
            (share (calculate-share amount (get percentage stakeholder-data)))
            (new-pending (+ (get pending-balance stakeholder-data) share))
            (new-total (+ (get total-earned stakeholder-data) share))
          )
          (asserts! (get active stakeholder-data) err-stakeholder-not-found)
          (map-set stakeholders stakeholder
            (merge stakeholder-data {
              pending-balance: new-pending,
              total-earned: new-total
            })
          )
          (ok share)
        )
      err-stakeholder-not-found
    )
  )
)

;; Claim pending balance
(define-public (claim-royalties)
  (match (map-get? stakeholders tx-sender)
    stakeholder-data
      (let
        (
          (pending (get pending-balance stakeholder-data))
        )
        (asserts! (> pending u0) err-insufficient-balance)
        (asserts! (get active stakeholder-data) err-stakeholder-not-found)
        
        (match (stx-transfer? pending (as-contract tx-sender) tx-sender)
          success
            (begin
              (map-set stakeholders tx-sender
                (merge stakeholder-data { pending-balance: u0 })
              )
              (var-set total-royalties-distributed 
                (+ (var-get total-royalties-distributed) pending)
              )
              (ok pending)
            )
          error err-transfer-failed
        )
      )
    err-stakeholder-not-found
  )
)

;; Toggle contract active status
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

;; Read-only Functions

(define-read-only (get-stakeholder-info (stakeholder principal))
  (map-get? stakeholders stakeholder)
)

(define-read-only (get-stakeholder-balance (stakeholder principal))
  (match (map-get? stakeholders stakeholder)
    stakeholder-data (ok (get pending-balance stakeholder-data))
    err-stakeholder-not-found
  )
)

(define-read-only (get-stakeholder-total-earned (stakeholder principal))
  (match (map-get? stakeholders stakeholder)
    stakeholder-data (ok (get total-earned stakeholder-data))
    err-stakeholder-not-found
  )
)

(define-read-only (get-total-royalties-distributed)
  (ok (var-get total-royalties-distributed))
)

(define-read-only (get-total-payments-received)
  (ok (var-get total-payments-received))
)

(define-read-only (get-stakeholder-count)
  (ok (var-get stakeholder-count))
)

(define-read-only (get-payment-history (payment-id uint))
  (map-get? payment-history payment-id)
)

(define-read-only (get-contract-status)
  (ok (var-get contract-active))
)

(define-read-only (is-stakeholder (address principal))
  (is-some (map-get? stakeholders address))
)

;; title: royalty-distributor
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

