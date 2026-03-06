;; Budget Monitoring System - Decentralized Government Spending Tracker
;; Citizens track government spending and vote on budget allocations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-invalid-proposal (err u104))
(define-constant err-insufficient-budget (err u105))
(define-constant err-proposal-not-approved (err u106))
(define-constant err-voting-closed (err u107))
(define-constant err-already-registered (err u108))
(define-constant err-invalid-amount (err u109))
(define-constant err-department-not-found (err u110))
(define-constant err-citizen-not-registered (err u111))
(define-constant err-proposal-already-approved (err u112))
(define-constant err-invalid-status (err u113))

;; Proposal status codes
(define-constant status-pending u1)
(define-constant status-voting u2)
(define-constant status-approved u3)
(define-constant status-rejected u4)
(define-constant status-completed u5)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var expenditure-counter uint u0)
(define-data-var department-counter uint u0)
(define-data-var minimum-votes-required uint u100)
(define-data-var voting-period-blocks uint u1440)

;; Data Maps

;; Department registry
(define-map departments
  { department-id: uint }
  {
    name: (string-ascii 100),
    head: principal,
    total-allocated: uint,
    total-spent: uint,
    active: bool,
    registered-at: uint
  }
)

;; Citizen registry for voting
(define-map citizens
  { citizen: principal }
  {
    registered-at: uint,
    total-votes-cast: uint,
    active: bool
  }
)

;; Budget proposals
(define-map proposals
  { proposal-id: uint }
  {
    department-id: uint,
    title: (string-ascii 200),
    description: (string-utf8 500),
    requested-amount: uint,
    category: (string-ascii 50),
    submitted-by: principal,
    submitted-at: uint,
    voting-ends-at: uint,
    status: uint,
    votes-for: uint,
    votes-against: uint,
    allocated-amount: uint,
    spent-amount: uint
  }
)

;; Voting records
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Expenditure records
(define-map expenditures
  { expenditure-id: uint }
  {
    proposal-id: uint,
    amount: uint,
    recipient: principal,
    purpose: (string-utf8 300),
    recorded-by: principal,
    recorded-at: uint,
    department-id: uint
  }
)

;; Administrator privileges
(define-map administrators
  { admin: principal }
  { granted-at: uint, active: bool }
)

;; Initialize contract owner as first administrator
(map-set administrators { admin: contract-owner } { granted-at: u0, active: true })

;; Private Functions

(define-private (is-administrator (account principal))
  (match (map-get? administrators { admin: account })
    admin-data (get active admin-data)
    false
  )
)

(define-private (is-department-head (account principal) (dept-id uint))
  (match (map-get? departments { department-id: dept-id })
    dept (is-eq (get head dept) account)
    false
  )
)

(define-private (is-citizen-active (citizen principal))
  (match (map-get? citizens { citizen: citizen })
    citizen-data (get active citizen-data)
    false
  )
)

(define-private (proposal-exists (proposal-id uint))
  (is-some (map-get? proposals { proposal-id: proposal-id }))
)

(define-private (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Public Functions

;; Register a new government department
(define-public (register-department (name (string-ascii 100)) (head principal))
  (let
    (
      (new-dept-id (+ (var-get department-counter) u1))
    )
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-proposal)
    
    (map-set departments
      { department-id: new-dept-id }
      {
        name: name,
        head: head,
        total-allocated: u0,
        total-spent: u0,
        active: true,
        registered-at: stacks-block-height
      }
    )
    (var-set department-counter new-dept-id)
    (ok new-dept-id)
  )
)

;; Register a citizen voter
(define-public (register-citizen (citizen principal))
  (begin
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (asserts! (is-none (map-get? citizens { citizen: citizen })) err-already-registered)
    
    (map-set citizens
      { citizen: citizen }
      {
        registered-at: stacks-block-height,
        total-votes-cast: u0,
        active: true
      }
    )
    (ok true)
  )
)

;; Submit a budget proposal
(define-public (submit-budget-proposal 
  (department-id uint)
  (title (string-ascii 200))
  (description (string-utf8 500))
  (requested-amount uint)
  (category (string-ascii 50))
)
  (let
    (
      (new-proposal-id (+ (var-get proposal-counter) u1))
      (voting-ends (+ stacks-block-height (var-get voting-period-blocks)))
    )
    (asserts! (is-some (map-get? departments { department-id: department-id })) err-department-not-found)
    (asserts! (or (is-administrator tx-sender) (is-department-head tx-sender department-id)) err-unauthorized)
    (asserts! (> requested-amount u0) err-invalid-amount)
    (asserts! (> (len title) u0) err-invalid-proposal)
    
    (map-set proposals
      { proposal-id: new-proposal-id }
      {
        department-id: department-id,
        title: title,
        description: description,
        requested-amount: requested-amount,
        category: category,
        submitted-by: tx-sender,
        submitted-at: stacks-block-height,
        voting-ends-at: voting-ends,
        status: status-voting,
        votes-for: u0,
        votes-against: u0,
        allocated-amount: u0,
        spent-amount: u0
      }
    )
    (var-set proposal-counter new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Vote on a budget proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (current-votes-for (get votes-for proposal))
      (current-votes-against (get votes-against proposal))
    )
    (asserts! (is-citizen-active tx-sender) err-citizen-not-registered)
    (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
    (asserts! (is-eq (get status proposal) status-voting) err-voting-closed)
    (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-voting-closed)
    
    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, voted-at: stacks-block-height }
    )
    
    ;; Update vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for (+ current-votes-for u1) current-votes-for),
        votes-against: (if vote-for current-votes-against (+ current-votes-against u1))
      })
    )
    
    ;; Update citizen vote count
    (match (map-get? citizens { citizen: tx-sender })
      citizen-data
        (map-set citizens
          { citizen: tx-sender }
          (merge citizen-data { total-votes-cast: (+ (get total-votes-cast citizen-data) u1) })
        )
      false
    )
    
    (ok true)
  )
)

;; Approve a proposal after voting ends
(define-public (approve-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (department (unwrap! (map-get? departments { department-id: (get department-id proposal) }) err-department-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    )
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (asserts! (is-eq (get status proposal) status-voting) err-invalid-status)
    (asserts! (>= total-votes (var-get minimum-votes-required)) err-invalid-proposal)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-invalid-proposal)
    
    ;; Update proposal status and allocate budget
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        status: status-approved,
        allocated-amount: (get requested-amount proposal)
      })
    )
    
    ;; Update department allocation
    (map-set departments
      { department-id: (get department-id proposal) }
      (merge department {
        total-allocated: (+ (get total-allocated department) (get requested-amount proposal))
      })
    )
    
    (ok true)
  )
)

;; Reject a proposal
(define-public (reject-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (asserts! (is-eq (get status proposal) status-voting) err-invalid-status)
    
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: status-rejected })
    )
    (ok true)
  )
)

;; Record an expenditure from approved budget
(define-public (record-expenditure
  (proposal-id uint)
  (amount uint)
  (recipient principal)
  (purpose (string-utf8 300))
)
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (department (unwrap! (map-get? departments { department-id: (get department-id proposal) }) err-department-not-found))
      (new-expenditure-id (+ (var-get expenditure-counter) u1))
      (new-spent-amount (+ (get spent-amount proposal) amount))
    )
    (asserts! (is-eq (get status proposal) status-approved) err-proposal-not-approved)
    (asserts! (or (is-administrator tx-sender) (is-department-head tx-sender (get department-id proposal))) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= new-spent-amount (get allocated-amount proposal)) err-insufficient-budget)
    
    ;; Record expenditure
    (map-set expenditures
      { expenditure-id: new-expenditure-id }
      {
        proposal-id: proposal-id,
        amount: amount,
        recipient: recipient,
        purpose: purpose,
        recorded-by: tx-sender,
        recorded-at: stacks-block-height,
        department-id: (get department-id proposal)
      }
    )
    
    ;; Update proposal spent amount
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { 
        spent-amount: new-spent-amount,
        status: (if (is-eq new-spent-amount (get allocated-amount proposal)) status-completed (get status proposal))
      })
    )
    
    ;; Update department spent amount
    (map-set departments
      { department-id: (get department-id proposal) }
      (merge department {
        total-spent: (+ (get total-spent department) amount)
      })
    )
    
    (var-set expenditure-counter new-expenditure-id)
    (ok new-expenditure-id)
  )
)

;; Grant administrator privileges
(define-public (add-administrator (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set administrators
      { admin: new-admin }
      { granted-at: stacks-block-height, active: true }
    )
    (ok true)
  )
)

;; Revoke administrator privileges
(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq admin contract-owner)) err-unauthorized)
    (match (map-get? administrators { admin: admin })
      admin-data
        (begin
          (map-set administrators
            { admin: admin }
            (merge admin-data { active: false })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Update voting parameters
(define-public (set-minimum-votes (new-minimum uint))
  (begin
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (var-set minimum-votes-required new-minimum)
    (ok true)
  )
)

(define-public (set-voting-period (blocks uint))
  (begin
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (asserts! (> blocks u0) err-invalid-amount)
    (var-set voting-period-blocks blocks)
    (ok true)
  )
)

;; Deactivate citizen
(define-public (deactivate-citizen (citizen principal))
  (begin
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (match (map-get? citizens { citizen: citizen })
      citizen-data
        (begin
          (map-set citizens
            { citizen: citizen }
            (merge citizen-data { active: false })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Reactivate citizen
(define-public (reactivate-citizen (citizen principal))
  (begin
    (asserts! (is-administrator tx-sender) err-unauthorized)
    (match (map-get? citizens { citizen: citizen })
      citizen-data
        (begin
          (map-set citizens
            { citizen: citizen }
            (merge citizen-data { active: true })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Read-Only Functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get department details
(define-read-only (get-department (department-id uint))
  (map-get? departments { department-id: department-id })
)

;; Get citizen details
(define-read-only (get-citizen (citizen principal))
  (map-get? citizens { citizen: citizen })
)

;; Get expenditure details
(define-read-only (get-expenditure (expenditure-id uint))
  (map-get? expenditures { expenditure-id: expenditure-id })
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if address is administrator
(define-read-only (is-admin (account principal))
  (is-administrator account)
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

;; Get current department counter
(define-read-only (get-department-count)
  (ok (var-get department-counter))
)

;; Get current expenditure counter
(define-read-only (get-expenditure-count)
  (ok (var-get expenditure-counter))
)

;; Get voting parameters
(define-read-only (get-minimum-votes)
  (ok (var-get minimum-votes-required))
)

(define-read-only (get-voting-period)
  (ok (var-get voting-period-blocks))
)

;; Calculate budget utilization percentage
(define-read-only (get-budget-utilization (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (let
        (
          (allocated (get allocated-amount proposal))
          (spent (get spent-amount proposal))
        )
        (if (is-eq allocated u0)
          (ok u0)
          (ok (/ (* spent u100) allocated))
        )
      )
    err-not-found
  )
)

;; Get department spending summary
(define-read-only (get-department-spending-summary (department-id uint))
  (match (map-get? departments { department-id: department-id })
    dept
      (ok {
        total-allocated: (get total-allocated dept),
        total-spent: (get total-spent dept),
        remaining: (- (get total-allocated dept) (get total-spent dept)),
        utilization-rate: (if (is-eq (get total-allocated dept) u0)
                            u0
                            (/ (* (get total-spent dept) u100) (get total-allocated dept)))
      })
    err-not-found
  )
)

;; Check if citizen has voted on proposal
(define-read-only (has-citizen-voted (proposal-id uint) (citizen principal))
  (ok (has-voted proposal-id citizen))
)

;; Get proposal voting status
(define-read-only (get-proposal-voting-status (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (ok {
        votes-for: (get votes-for proposal),
        votes-against: (get votes-against proposal),
        total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
        voting-ends-at: (get voting-ends-at proposal),
        is-voting-open: (and 
          (is-eq (get status proposal) status-voting)
          (<= stacks-block-height (get voting-ends-at proposal))
        ),
        status: (get status proposal)
      })
    err-not-found
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: budget-tracker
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

