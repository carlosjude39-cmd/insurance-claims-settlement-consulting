(define-map claims
  { claim-id: uint }
  {
    claimant: principal,
    claim-amount: uint,
    status: (string-ascii 30),
    damage-description: (string-ascii 200),
    filed-date: uint,
    resolved-date: (optional uint),
    status-updated-at: uint
  }
)

(define-map settlement-proposals
  { proposal-id: uint }
  {
    claim-id: uint,
    proposer: principal,
    proposed-amount: uint,
    rationale: (string-ascii 300),
    status: (string-ascii 20),
    created-date: uint
  }
)

(define-map structured-settlements
  { settlement-id: uint }
  {
    claim-id: uint,
    settlement-amount: uint,
    payment-schedule: (list 10 uint),
    beneficiary: principal,
    created-date: uint
  }
)

(define-data-var claim-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var settlement-counter uint u0)

(define-public (file-claim (amount uint) (description (string-ascii 200)))
  (let ((claim-id (+ (var-get claim-counter) u1)))
    (map-insert claims
      { claim-id: claim-id }
      {
        claimant: tx-sender,
        claim-amount: amount,
        status: "submitted",
        damage-description: description,
        filed-date: u0,
        resolved-date: none,
        status-updated-at: u0
      }
    )
    (var-set claim-counter claim-id)
    (ok claim-id)
  )
)

(define-public (create-settlement-proposal (claim-id uint) (proposed-amount uint) (rationale (string-ascii 300)))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    (map-insert settlement-proposals
      { proposal-id: proposal-id }
      {
        claim-id: claim-id,
        proposer: tx-sender,
        proposed-amount: proposed-amount,
        rationale: rationale,
        status: "under-review",
        created-date: u0
      }
    )
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (approve-settlement-proposal (proposal-id uint))
  (match (map-get? settlement-proposals { proposal-id: proposal-id })
    proposal (begin
      (map-set settlement-proposals
        { proposal-id: proposal-id }
        (merge proposal { status: "approved" })
      )
      (ok true)
    )
    (err ERR_PROPOSAL_NOT_FOUND)
  )
)

(define-public (reject-settlement-proposal (proposal-id uint))
  (match (map-get? settlement-proposals { proposal-id: proposal-id })
    proposal (begin
      (map-set settlement-proposals
        { proposal-id: proposal-id }
        (merge proposal { status: "rejected" })
      )
      (ok true)
    )
    (err ERR_PROPOSAL_NOT_FOUND)
  )
)

(define-public (create-structured-settlement (claim-id uint) (settlement-amount uint) (payment-schedule (list 10 uint)))
  (let ((settlement-id (+ (var-get settlement-counter) u1)))
    (match (map-get? claims { claim-id: claim-id })
      claim (begin
        (map-insert structured-settlements
          { settlement-id: settlement-id }
          {
            claim-id: claim-id,
            settlement-amount: settlement-amount,
            payment-schedule: payment-schedule,
            beneficiary: (get claimant claim),
            created-date: u0
          }
        )
        (var-set settlement-counter settlement-id)
        (ok settlement-id)
      )
      (err ERR_CLAIM_NOT_FOUND)
    )
  )
)

(define-public (update-claim-status (claim-id uint) (new-status (string-ascii 30)))
  (match (map-get? claims { claim-id: claim-id })
    claim (begin
      (map-set claims
        { claim-id: claim-id }
        (merge claim { status: new-status })
      )
      (ok true)
    )
    (err ERR_CLAIM_NOT_FOUND)
  )
)

(define-public (finalize-claim (claim-id uint))
  (match (map-get? claims { claim-id: claim-id })
    claim (begin
      (map-set claims
        { claim-id: claim-id }
        (merge claim { status: "finalized", resolved-date: (some u0), status-updated-at: u0 })
      )
      (ok true)
    )
    (err ERR_CLAIM_NOT_FOUND)
  )
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? settlement-proposals { proposal-id: proposal-id })
)

(define-read-only (get-settlement (settlement-id uint))
  (map-get? structured-settlements { settlement-id: settlement-id })
)

(define-constant ERR_CLAIM_NOT_FOUND (err u1))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u2))
(define-constant ERR_SETTLEMENT_NOT_FOUND (err u3))
