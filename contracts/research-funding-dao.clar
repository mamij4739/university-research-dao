;; University Research Funding DAO Smart Contract
;; A decentralized system for submitting, voting on, and funding academic research proposals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-invalid-proposal (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-funded (err u106))
(define-constant err-voting-ended (err u107))
(define-constant err-voting-not-ended (err u108))
(define-constant err-quorum-not-met (err u109))
(define-constant err-proposal-rejected (err u110))
(define-constant err-invalid-amount (err u111))
(define-constant err-member-exists (err u112))

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var quorum-percentage uint u51)
(define-data-var total-voting-power uint u0)

;; Data Maps
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    funding-amount: uint,
    yes-votes: uint,
    no-votes: uint,
    abstain-votes: uint,
    total-votes: uint,
    status: (string-ascii 20),
    voting-start: uint,
    voting-end: uint,
    created-at: uint
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote-type: (string-ascii 10), vote-weight: uint }
)

(define-map members
  { member: principal }
  { voting-power: uint, joined-at: uint, active: bool }
)

(define-map proposal-funds-released
  { proposal-id: uint }
  { released: bool, release-block: uint }
)

;; Private Functions

(define-private (calculate-vote-percentage (vote-count uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* vote-count u100) total)
  )
)

(define-private (has-quorum (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) false))
      (total-power (var-get total-voting-power))
      (votes-cast (get total-votes proposal))
      (vote-percentage (calculate-vote-percentage votes-cast total-power))
      (quorum (var-get quorum-percentage))
    )
    (>= vote-percentage quorum)
  )
)

(define-private (is-proposal-approved (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) false))
      (yes (get yes-votes proposal))
      (no (get no-votes proposal))
    )
    (> yes no)
  )
)

;; Read-Only Functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-member (member principal))
  (map-get? members { member: member })
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

(define-read-only (get-total-voting-power)
  (ok (var-get total-voting-power))
)

(define-read-only (get-quorum-percentage)
  (ok (var-get quorum-percentage))
)

(define-read-only (check-if-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (is-member (address principal))
  (match (map-get? members { member: address })
    member-data (get active member-data)
    false
  )
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok (get status proposal))
    (err err-invalid-proposal)
  )
)

(define-read-only (funds-released (proposal-id uint))
  (match (map-get? proposal-funds-released { proposal-id: proposal-id })
    release-data (ok (get released release-data))
    (ok false)
  )
)

;; Public Functions

(define-public (add-member (new-member principal) (voting-power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? members { member: new-member })) err-member-exists)
    (map-set members
      { member: new-member }
      { voting-power: voting-power, joined-at: stacks-block-height, active: true }
    )
    (var-set total-voting-power (+ (var-get total-voting-power) voting-power))
    (ok true)
  )
)

(define-public (update-member-status (member principal) (active bool))
  (let
    (
      (member-data (unwrap! (map-get? members { member: member }) err-not-member))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set members
      { member: member }
      (merge member-data { active: active })
    )
    (ok true)
  )
)

(define-public (submit-proposal (title (string-ascii 100)) (description (string-ascii 500)) (funding-amount uint) (voting-duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (member-data (unwrap! (map-get? members { member: tx-sender }) err-not-member))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (> funding-amount u0) err-invalid-amount)
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        funding-amount: funding-amount,
        yes-votes: u0,
        no-votes: u0,
        abstain-votes: u0,
        total-votes: u0,
        status: "active",
        voting-start: stacks-block-height,
        voting-end: (+ stacks-block-height voting-duration),
        created-at: stacks-block-height
      }
    )
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-invalid-proposal))
      (member-data (unwrap! (map-get? members { member: tx-sender }) err-not-member))
      (vote-weight (get voting-power member-data))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
    (asserts! (<= stacks-block-height (get voting-end proposal)) err-voting-ended)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
    
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote-type: (if vote-yes "yes" "no"), vote-weight: vote-weight }
    )
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        yes-votes: (if vote-yes (+ (get yes-votes proposal) vote-weight) (get yes-votes proposal)),
        no-votes: (if vote-yes (get no-votes proposal) (+ (get no-votes proposal) vote-weight)),
        total-votes: (+ (get total-votes proposal) vote-weight)
      })
    )
    (ok true)
  )
)

(define-public (vote-abstain (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-invalid-proposal))
      (member-data (unwrap! (map-get? members { member: tx-sender }) err-not-member))
      (vote-weight (get voting-power member-data))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
    (asserts! (<= stacks-block-height (get voting-end proposal)) err-voting-ended)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
    
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote-type: "abstain", vote-weight: vote-weight }
    )
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        abstain-votes: (+ (get abstain-votes proposal) vote-weight),
        total-votes: (+ (get total-votes proposal) vote-weight)
      })
    )
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-invalid-proposal))
    )
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
    (asserts! (> stacks-block-height (get voting-end proposal)) err-voting-not-ended)
    
    (if (has-quorum proposal-id)
      (if (is-proposal-approved proposal-id)
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "approved" })
          )
          (ok true)
        )
        (begin
          (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { status: "rejected" })
          )
          (ok false)
        )
      )
      (begin
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { status: "rejected" })
        )
        (ok false)
      )
    )
  )
)

(define-public (deposit-to-treasury (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (release-funds (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-invalid-proposal))
      (funding-amount (get funding-amount proposal))
      (already-released (default-to false (get released (map-get? proposal-funds-released { proposal-id: proposal-id }))))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status proposal) "approved") err-proposal-rejected)
    (asserts! (not already-released) err-already-funded)
    (asserts! (>= (var-get treasury-balance) funding-amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? funding-amount tx-sender (get proposer proposal))))
    (var-set treasury-balance (- (var-get treasury-balance) funding-amount))
    
    (map-set proposal-funds-released
      { proposal-id: proposal-id }
      { released: true, release-block: stacks-block-height }
    )
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: "funded" })
    )
    (ok true)
  )
)

(define-public (mark-proposal-completed (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-invalid-proposal))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status proposal) "funded") err-invalid-proposal)
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: "completed" })
    )
    (ok true)
  )
)

(define-public (update-quorum (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> new-quorum u0) (<= new-quorum u100)) err-invalid-amount)
    (var-set quorum-percentage new-quorum)
    (ok true)
  )
)

;; title: research-funding-dao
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

