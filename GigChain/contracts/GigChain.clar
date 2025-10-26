;; GigChain - Decentralized Gig Economy Platform on Stacks
;; A trustless marketplace connecting hirers with workers using Bitcoin-backed escrow

;; Constants
(define-constant contract-administrator tx-sender)
(define-constant err-admin-restricted (err u100))
(define-constant err-resource-missing (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-account-exists (err u103))
(define-constant err-invalid-funds (err u104))
(define-constant err-gig-unavailable (err u105))
(define-constant err-duplicate-proposal (err u106))
(define-constant err-balance-insufficient (err u107))

;; Platform service fee (2.5% = 250 basis points)
(define-data-var service-fee-rate uint u250)

;; Identity counters
(define-data-var gig-id-tracker uint u0)
(define-data-var proposal-id-tracker uint u0)

;; Gig status constants
(define-constant STATUS-OPEN u1)
(define-constant STATUS-ACTIVE u2)
(define-constant STATUS-COMPLETE u3)
(define-constant STATUS-CANCELLED u4)

;; Data Maps
(define-map gigs
  uint
  {
    hirer: principal,
    gig-title: (string-ascii 100),
    gig-details: (string-utf8 500),
    compensation: uint,
    escrowed-funds: uint,
    gig-status: uint,
    assigned-worker: (optional principal),
    created-height: uint,
    completion-deadline: uint
  }
)

(define-map proposals
  uint
  {
    gig-id: uint,
    worker: principal,
    cover-letter: (string-utf8 500),
    requested-amount: uint,
    proposal-timestamp: uint
  }
)

(define-map gig-proposals
  { gig-id: uint, worker: principal }
  uint
)

(define-map worker-accounts
  principal
  {
    username: (string-ascii 50),
    profile-description: (string-utf8 200),
    gigs-fulfilled: uint,
    total-revenue: uint,
    quality-rating: uint
  }
)

;; Read-only functions
(define-read-only (fetch-gig (gig-id uint))
  (map-get? gigs gig-id)
)

(define-read-only (fetch-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (fetch-worker-account (worker principal))
  (map-get? worker-accounts worker)
)

(define-read-only (fetch-service-fee-rate)
  (var-get service-fee-rate)
)

(define-read-only (verify-proposal-submitted (gig-id uint) (worker principal))
  (is-some (map-get? gig-proposals { gig-id: gig-id, worker: worker }))
)

(define-read-only (fetch-current-height)
  stacks-block-height
)

;; Public functions

;; Register worker account
(define-public (create-worker-account (username (string-ascii 50)) (profile-description (string-utf8 200)))
  (let
    (
      (existing-account (map-get? worker-accounts tx-sender))
    )
    (asserts! (is-none existing-account) err-account-exists)
    (ok (map-set worker-accounts tx-sender {
      username: username,
      profile-description: profile-description,
      gigs-fulfilled: u0,
      total-revenue: u0,
      quality-rating: u0
    }))
  )
)

;; Post a new gig
(define-public (publish-gig 
  (gig-title (string-ascii 100))
  (gig-details (string-utf8 500))
  (compensation uint)
  (completion-deadline uint))
  (let
    (
      (gig-id (+ (var-get gig-id-tracker) u1))
    )
    (asserts! (> compensation u0) err-invalid-funds)
    
    ;; Transfer funds to contract escrow
    (try! (stx-transfer? compensation tx-sender (as-contract tx-sender)))
    
    (map-set gigs gig-id {
      hirer: tx-sender,
      gig-title: gig-title,
      gig-details: gig-details,
      compensation: compensation,
      escrowed-funds: compensation,
      gig-status: STATUS-OPEN,
      assigned-worker: none,
      created-height: stacks-block-height,
      completion-deadline: completion-deadline
    })
    
    (var-set gig-id-tracker gig-id)
    (ok gig-id)
  )
)

;; Submit a proposal for a gig
(define-public (send-proposal
  (gig-id uint)
  (cover-letter (string-utf8 500))
  (requested-amount uint))
  (let
    (
      (gig (unwrap! (map-get? gigs gig-id) err-resource-missing))
      (proposal-id (+ (var-get proposal-id-tracker) u1))
    )
    (asserts! (is-eq (get gig-status gig) STATUS-OPEN) err-gig-unavailable)
    (asserts! (not (verify-proposal-submitted gig-id tx-sender)) err-duplicate-proposal)
    (asserts! (<= requested-amount (get compensation gig)) err-invalid-funds)
    
    (map-set proposals proposal-id {
      gig-id: gig-id,
      worker: tx-sender,
      cover-letter: cover-letter,
      requested-amount: requested-amount,
      proposal-timestamp: stacks-block-height
    })
    
    (map-set gig-proposals 
      { gig-id: gig-id, worker: tx-sender }
      proposal-id
    )
    
    (var-set proposal-id-tracker proposal-id)
    (ok proposal-id)
  )
)

;; Hirer assigns gig to worker
(define-public (assign-gig (gig-id uint) (worker principal))
  (let
    (
      (gig (unwrap! (map-get? gigs gig-id) err-resource-missing))
    )
    (asserts! (is-eq tx-sender (get hirer gig)) err-access-denied)
    (asserts! (is-eq (get gig-status gig) STATUS-OPEN) err-gig-unavailable)
    (asserts! (verify-proposal-submitted gig-id worker) err-resource-missing)
    
    (map-set gigs gig-id (merge gig {
      gig-status: STATUS-ACTIVE,
      assigned-worker: (some worker)
    }))
    
    (ok true)
  )
)

;; Complete gig and distribute payment
(define-public (complete-gig (gig-id uint))
  (let
    (
      (gig (unwrap! (map-get? gigs gig-id) err-resource-missing))
      (worker (unwrap! (get assigned-worker gig) err-resource-missing))
      (total-escrowed (get escrowed-funds gig))
      (platform-fee (/ (* total-escrowed (var-get service-fee-rate)) u10000))
      (worker-earnings (- total-escrowed platform-fee))
      (worker-data (default-to 
        { username: "", profile-description: u"", gigs-fulfilled: u0, total-revenue: u0, quality-rating: u0 }
        (map-get? worker-accounts worker)))
    )
    (asserts! (is-eq tx-sender (get hirer gig)) err-access-denied)
    (asserts! (is-eq (get gig-status gig) STATUS-ACTIVE) err-gig-unavailable)
    
    ;; Transfer payment to worker
    (try! (as-contract (stx-transfer? worker-earnings tx-sender worker)))
    
    ;; Transfer service fee to administrator
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-administrator)))
    
    ;; Update gig status
    (map-set gigs gig-id (merge gig { gig-status: STATUS-COMPLETE }))
    
    ;; Update worker metrics
    (map-set worker-accounts worker (merge worker-data {
      gigs-fulfilled: (+ (get gigs-fulfilled worker-data) u1),
      total-revenue: (+ (get total-revenue worker-data) worker-earnings)
    }))
    
    (ok true)
  )
)

;; Cancel gig and refund escrow
(define-public (cancel-gig (gig-id uint))
  (let
    (
      (gig (unwrap! (map-get? gigs gig-id) err-resource-missing))
      (refund (get escrowed-funds gig))
    )
    (asserts! (is-eq tx-sender (get hirer gig)) err-access-denied)
    (asserts! (is-eq (get gig-status gig) STATUS-OPEN) err-gig-unavailable)
    
    ;; Refund escrow to hirer
    (try! (as-contract (stx-transfer? refund tx-sender (get hirer gig))))
    
    ;; Update gig status
    (map-set gigs gig-id (merge gig { 
      gig-status: STATUS-CANCELLED,
      escrowed-funds: u0
    }))
    
    (ok true)
  )
)

;; Admin: Modify platform service fee
(define-public (modify-service-fee (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) err-admin-restricted)
    (asserts! (<= new-fee-rate u1000) err-invalid-funds) ;; Cap at 10%
    (var-set service-fee-rate new-fee-rate)
    (ok true)
  )
)