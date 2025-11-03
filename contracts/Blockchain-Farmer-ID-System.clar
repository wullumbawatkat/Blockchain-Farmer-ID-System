(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_FARMER_NOT_FOUND (err u101))
(define-constant ERR_FARMER_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_SUBSIDY_NOT_FOUND (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_ALREADY_CLAIMED (err u106))
(define-constant ERR_ACHIEVEMENT_NOT_FOUND (err u107))
(define-constant ERR_ACHIEVEMENT_ALREADY_EARNED (err u108))

(define-constant ERR_INVALID_REPUTATION_ACTION (err u109))
(define-constant ERR_REPUTATION_SCORE_LIMIT (err u110))

(define-constant ERR_COLLECTIVE_NOT_FOUND (err u111))
(define-constant ERR_NOT_COLLECTIVE_MEMBER (err u112))
(define-constant ERR_COLLECTIVE_FULL (err u113))
(define-constant ERR_ALREADY_IN_COLLECTIVE (err u114))


(define-constant ERR_HARVEST_NOT_FOUND (err u115))
(define-constant ERR_INVALID_HARVEST_DATA (err u116))

(define-constant ERR_PROOF_NOT_FOUND (err u117))
(define-constant ERR_PROOF_ALREADY_EXISTS (err u118))

(define-data-var next-harvest-id uint u1)

(define-data-var next-collective-id uint u1)
(define-data-var max-collective-members uint u8)

(define-data-var reputation-base-score uint u500)
(define-data-var reputation-max-score uint u1000)
(define-data-var reputation-min-score uint u0)

(define-data-var next-achievement-id uint u1)

(define-data-var next-farmer-id uint u1)
(define-data-var next-subsidy-id uint u1)
(define-data-var total-subsidies-distributed uint u0)

(define-map farmers
  { farmer-id: uint }
  {
    wallet: principal,
    name: (string-ascii 50),
    location: (string-ascii 100),
    farm-size: uint,
    crop-type: (string-ascii 30),
    status: (string-ascii 20),
    registration-block: uint,
    verified: bool
  }
)

(define-map farmer-wallet-to-id
  { wallet: principal }
  { farmer-id: uint }
)

(define-map subsidies
  { subsidy-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    amount: uint,
    eligibility-criteria: (string-ascii 100),
    active: bool,
    created-block: uint
  }
)

(define-map subsidy-claims
  { farmer-id: uint, subsidy-id: uint }
  {
    claimed: bool,
    claim-block: uint,
    amount-received: uint
  }
)

(define-map authorized-verifiers
  { verifier: principal }
  { authorized: bool }
)

(define-public (register-farmer (name (string-ascii 50)) (location (string-ascii 100)) (farm-size uint) (crop-type (string-ascii 30)))
  (let
    (
      (farmer-id (var-get next-farmer-id))
      (existing-farmer (map-get? farmer-wallet-to-id { wallet: tx-sender }))
    )
    (asserts! (is-none existing-farmer) ERR_FARMER_ALREADY_EXISTS)
    (map-set farmers
      { farmer-id: farmer-id }
      {
        wallet: tx-sender,
        name: name,
        location: location,
        farm-size: farm-size,
        crop-type: crop-type,
        status: "pending",
        registration-block: stacks-block-height,
        verified: false
      }
    )
    (map-set farmer-wallet-to-id
      { wallet: tx-sender }
      { farmer-id: farmer-id }
    )
    (var-set next-farmer-id (+ farmer-id u1))
    (ok farmer-id)
  )
)

(define-public (verify-farmer (farmer-id uint))
  (let
    (
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) is-authorized) ERR_UNAUTHORIZED)
    (map-set farmers
      { farmer-id: farmer-id }
      (merge farmer { verified: true, status: "verified" })
    )
    (ok true)
  )
)

(define-public (add-authorized-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (remove-authorized-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set authorized-verifiers
      { verifier: verifier }
      { authorized: false }
    )
    (ok true)
  )
)

(define-public (create-subsidy (name (string-ascii 50)) (description (string-ascii 200)) (amount uint) (eligibility-criteria (string-ascii 100)))
  (let
    (
      (subsidy-id (var-get next-subsidy-id))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set subsidies
      { subsidy-id: subsidy-id }
      {
        name: name,
        description: description,
        amount: amount,
        eligibility-criteria: eligibility-criteria,
        active: true,
        created-block: stacks-block-height
      }
    )
    (var-set next-subsidy-id (+ subsidy-id u1))
    (ok subsidy-id)
  )
)

(define-public (claim-subsidy (subsidy-id uint))
  (let
    (
      (farmer-lookup (unwrap! (map-get? farmer-wallet-to-id { wallet: tx-sender }) ERR_FARMER_NOT_FOUND))
      (farmer-id (get farmer-id farmer-lookup))
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (subsidy (unwrap! (map-get? subsidies { subsidy-id: subsidy-id }) ERR_SUBSIDY_NOT_FOUND))
      (existing-claim (map-get? subsidy-claims { farmer-id: farmer-id, subsidy-id: subsidy-id }))
    )
    (asserts! (get verified farmer) ERR_UNAUTHORIZED)
    (asserts! (get active subsidy) ERR_INVALID_STATUS)
    (asserts! (is-none existing-claim) ERR_ALREADY_CLAIMED)
    (map-set subsidy-claims
      { farmer-id: farmer-id, subsidy-id: subsidy-id }
      {
        claimed: true,
        claim-block: stacks-block-height,
        amount-received: (get amount subsidy)
      }
    )
    (var-set total-subsidies-distributed (+ (var-get total-subsidies-distributed) (get amount subsidy)))
    (ok (get amount subsidy))
  )
)

(define-public (update-farmer-status (farmer-id uint) (new-status (string-ascii 20)))
  (let
    (
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) is-authorized) ERR_UNAUTHORIZED)
    (map-set farmers
      { farmer-id: farmer-id }
      (merge farmer { status: new-status })
    )
    (ok true)
  )
)

(define-public (deactivate-subsidy (subsidy-id uint))
  (let
    (
      (subsidy (unwrap! (map-get? subsidies { subsidy-id: subsidy-id }) ERR_SUBSIDY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set subsidies
      { subsidy-id: subsidy-id }
      (merge subsidy { active: false })
    )
    (ok true)
  )
)

(define-read-only (get-farmer (farmer-id uint))
  (map-get? farmers { farmer-id: farmer-id })
)

(define-read-only (get-farmer-by-wallet (wallet principal))
  (match (map-get? farmer-wallet-to-id { wallet: wallet })
    farmer-lookup (map-get? farmers { farmer-id: (get farmer-id farmer-lookup) })
    none
  )
)

(define-read-only (get-subsidy (subsidy-id uint))
  (map-get? subsidies { subsidy-id: subsidy-id })
)

(define-read-only (get-subsidy-claim (farmer-id uint) (subsidy-id uint))
  (map-get? subsidy-claims { farmer-id: farmer-id, subsidy-id: subsidy-id })
)

(define-read-only (is-farmer-verified (farmer-id uint))
  (match (map-get? farmers { farmer-id: farmer-id })
    farmer (get verified farmer)
    false
  )
)

(define-read-only (is-verifier-authorized (verifier principal))
  (default-to false (get authorized (map-get? authorized-verifiers { verifier: verifier })))
)

(define-read-only (get-total-subsidies-distributed)
  (var-get total-subsidies-distributed)
)

(define-read-only (get-next-farmer-id)
  (var-get next-farmer-id)
)

(define-read-only (get-next-subsidy-id)
  (var-get next-subsidy-id)
)

(define-read-only (has-claimed-subsidy (farmer-id uint) (subsidy-id uint))
  (match (map-get? subsidy-claims { farmer-id: farmer-id, subsidy-id: subsidy-id })
    claim (get claimed claim)
    false
  )
)


(define-map achievement-definitions
  { achievement-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 100),
    badge-icon: (string-ascii 20),
    requirements: (string-ascii 80),
    reward-type: (string-ascii 30),
    active: bool
  }
)

(define-map farmer-achievements
  { farmer-id: uint, achievement-id: uint }
  {
    earned: bool,
    earned-block: uint,
    bonus-applied: bool
  }
)

(define-map farmer-achievement-stats
  { farmer-id: uint }
  {
    total-achievements: uint,
    achievement-score: uint,
    last-achievement-block: uint
  }
)

(define-public (create-achievement (name (string-ascii 50)) (description (string-ascii 100)) (badge-icon (string-ascii 20)) (requirements (string-ascii 80)) (reward-type (string-ascii 30)))
  (let
    (
      (achievement-id (var-get next-achievement-id))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set achievement-definitions
      { achievement-id: achievement-id }
      {
        name: name,
        description: description,
        badge-icon: badge-icon,
        requirements: requirements,
        reward-type: reward-type,
        active: true
      }
    )
    (var-set next-achievement-id (+ achievement-id u1))
    (ok achievement-id)
  )
)

(define-public (award-achievement (farmer-id uint) (achievement-id uint))
  (let
    (
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (achievement (unwrap! (map-get? achievement-definitions { achievement-id: achievement-id }) ERR_ACHIEVEMENT_NOT_FOUND))
      (existing-award (map-get? farmer-achievements { farmer-id: farmer-id, achievement-id: achievement-id }))
      (current-stats (default-to { total-achievements: u0, achievement-score: u0, last-achievement-block: u0 } (map-get? farmer-achievement-stats { farmer-id: farmer-id })))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) is-authorized) ERR_UNAUTHORIZED)
    (asserts! (get active achievement) ERR_INVALID_STATUS)
    (asserts! (is-none existing-award) ERR_ACHIEVEMENT_ALREADY_EARNED)
    (map-set farmer-achievements
      { farmer-id: farmer-id, achievement-id: achievement-id }
      {
        earned: true,
        earned-block: stacks-block-height,
        bonus-applied: false
      }
    )
    (map-set farmer-achievement-stats
      { farmer-id: farmer-id }
      {
        total-achievements: (+ (get total-achievements current-stats) u1),
        achievement-score: (+ (get achievement-score current-stats) u10),
        last-achievement-block: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-read-only (get-achievement (achievement-id uint))
  (map-get? achievement-definitions { achievement-id: achievement-id })
)

(define-read-only (get-farmer-achievement (farmer-id uint) (achievement-id uint))
  (map-get? farmer-achievements { farmer-id: farmer-id, achievement-id: achievement-id })
)

(define-read-only (get-farmer-achievement-stats (farmer-id uint))
  (map-get? farmer-achievement-stats { farmer-id: farmer-id })
)

(define-read-only (has-achievement (farmer-id uint) (achievement-id uint))
  (match (map-get? farmer-achievements { farmer-id: farmer-id, achievement-id: achievement-id })
    award (get earned award)
    false
  )
)


(define-map farmer-reputation-scores
  { farmer-id: uint }
  {
    current-score: uint,
    total-positive-actions: uint,
    total-negative-actions: uint,
    last-updated-block: uint,
    reputation-level: (string-ascii 20)
  }
)

(define-map reputation-action-weights
  { action-type: (string-ascii 30) }
  {
    score-modifier: int,
    active: bool,
    description: (string-ascii 100)
  }
)

(define-public (initialize-reputation-system)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set reputation-action-weights { action-type: "verified_registration" } { score-modifier: 50, active: true, description: "Farmer successfully verified" })
    (map-set reputation-action-weights { action-type: "subsidy_claimed" } { score-modifier: 10, active: true, description: "Subsidy claimed appropriately" })
    (map-set reputation-action-weights { action-type: "achievement_earned" } { score-modifier: 25, active: true, description: "Achievement milestone reached" })
    (map-set reputation-action-weights { action-type: "fraud_reported" } { score-modifier: -200, active: true, description: "Fraudulent activity detected" })
    (map-set reputation-action-weights { action-type: "violation_minor" } { score-modifier: -50, active: true, description: "Minor policy violation" })
    (ok true)
  )
)

(define-private (calculate-reputation-level (score uint))
  (if (>= score u800)
    "excellent"
    (if (>= score u600)
      "good"
      (if (>= score u400)
        "average"
        (if (>= score u200)
          "poor"
          "critical"
        )
      )
    )
  )
)

(define-public (update-farmer-reputation (farmer-id uint) (action-type (string-ascii 30)))
  (let
    (
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (action-weight (unwrap! (map-get? reputation-action-weights { action-type: action-type }) ERR_INVALID_REPUTATION_ACTION))
      (current-reputation (default-to { current-score: (var-get reputation-base-score), total-positive-actions: u0, total-negative-actions: u0, last-updated-block: u0, reputation-level: "average" } (map-get? farmer-reputation-scores { farmer-id: farmer-id })))
      (score-change (get score-modifier action-weight))
      (new-score (if (< score-change 0)
                    (if (>= (get current-score current-reputation) (to-uint (- 0 score-change)))
                      (- (get current-score current-reputation) (to-uint (- 0 score-change)))
                      (var-get reputation-min-score)
                    )
                    (if (<= (+ (get current-score current-reputation) (to-uint score-change)) (var-get reputation-max-score))
                      (+ (get current-score current-reputation) (to-uint score-change))
                      (var-get reputation-max-score)
                    )
                 ))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) is-authorized) ERR_UNAUTHORIZED)
    (asserts! (get active action-weight) ERR_INVALID_REPUTATION_ACTION)
    (map-set farmer-reputation-scores
      { farmer-id: farmer-id }
      {
        current-score: new-score,
        total-positive-actions: (if (> score-change 0) (+ (get total-positive-actions current-reputation) u1) (get total-positive-actions current-reputation)),
        total-negative-actions: (if (< score-change 0) (+ (get total-negative-actions current-reputation) u1) (get total-negative-actions current-reputation)),
        last-updated-block: stacks-block-height,
        reputation-level: (calculate-reputation-level new-score)
      }
    )
    (ok new-score)
  )
)

(define-read-only (get-farmer-reputation (farmer-id uint))
  (map-get? farmer-reputation-scores { farmer-id: farmer-id })
)

(define-read-only (get-reputation-action-weight (action-type (string-ascii 30)))
  (map-get? reputation-action-weights { action-type: action-type })
)

(define-read-only (is-farmer-high-reputation (farmer-id uint))
  (match (map-get? farmer-reputation-scores { farmer-id: farmer-id })
    reputation (>= (get current-score reputation) u600)
    false
  )
)


(define-map farmer-collectives
  { collective-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 100),
    founder-id: uint,
    member-count: uint,
    total-farm-size: uint,
    established-block: uint,
    active: bool
  }
)

(define-map collective-memberships
  { farmer-id: uint }
  { collective-id: uint, joined-block: uint, role: (string-ascii 20) }
)

(define-public (create-collective (name (string-ascii 50)) (description (string-ascii 100)))
  (let
    (
      (collective-id (var-get next-collective-id))
      (farmer-lookup (unwrap! (map-get? farmer-wallet-to-id { wallet: tx-sender }) ERR_FARMER_NOT_FOUND))
      (farmer-id (get farmer-id farmer-lookup))
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (existing-membership (map-get? collective-memberships { farmer-id: farmer-id }))
    )
    (asserts! (get verified farmer) ERR_UNAUTHORIZED)
    (asserts! (is-none existing-membership) ERR_ALREADY_IN_COLLECTIVE)
    (map-set farmer-collectives
      { collective-id: collective-id }
      {
        name: name,
        description: description,
        founder-id: farmer-id,
        member-count: u1,
        total-farm-size: (get farm-size farmer),
        established-block: stacks-block-height,
        active: true
      }
    )
    (map-set collective-memberships
      { farmer-id: farmer-id }
      { collective-id: collective-id, joined-block: stacks-block-height, role: "founder" }
    )
    (var-set next-collective-id (+ collective-id u1))
    (ok collective-id)
  )
)

(define-public (join-collective (collective-id uint))
  (let
    (
      (farmer-lookup (unwrap! (map-get? farmer-wallet-to-id { wallet: tx-sender }) ERR_FARMER_NOT_FOUND))
      (farmer-id (get farmer-id farmer-lookup))
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (collective (unwrap! (map-get? farmer-collectives { collective-id: collective-id }) ERR_COLLECTIVE_NOT_FOUND))
      (existing-membership (map-get? collective-memberships { farmer-id: farmer-id }))
    )
    (asserts! (get verified farmer) ERR_UNAUTHORIZED)
    (asserts! (get active collective) ERR_INVALID_STATUS)
    (asserts! (is-none existing-membership) ERR_ALREADY_IN_COLLECTIVE)
    (asserts! (< (get member-count collective) (var-get max-collective-members)) ERR_COLLECTIVE_FULL)
    (map-set farmer-collectives
      { collective-id: collective-id }
      (merge collective {
        member-count: (+ (get member-count collective) u1),
        total-farm-size: (+ (get total-farm-size collective) (get farm-size farmer))
      })
    )
    (map-set collective-memberships
      { farmer-id: farmer-id }
      { collective-id: collective-id, joined-block: stacks-block-height, role: "member" }
    )
    (ok true)
  )
)

(define-read-only (get-collective (collective-id uint))
  (map-get? farmer-collectives { collective-id: collective-id })
)

(define-read-only (get-farmer-collective-membership (farmer-id uint))
  (map-get? collective-memberships { farmer-id: farmer-id })
)

(define-map harvest-records
  { harvest-id: uint }
  {
    farmer-id: uint,
    crop-type: (string-ascii 30),
    yield-amount: uint,
    harvest-block: uint,
    season: (string-ascii 20),
    verified: bool,
    verified-by: (optional principal),
    verification-block: (optional uint)
  }
)

(define-map farmer-harvest-stats
  { farmer-id: uint }
  {
    total-harvests: uint,
    total-yield: uint,
    last-harvest-block: uint,
    verified-harvests: uint
  }
)

(define-map farmer-harvest-index
  { farmer-id: uint, index: uint }
  { harvest-id: uint }
)

(define-public (record-harvest (crop-type (string-ascii 30)) (yield-amount uint) (season (string-ascii 20)))
  (let
    (
      (harvest-id (var-get next-harvest-id))
      (farmer-lookup (unwrap! (map-get? farmer-wallet-to-id { wallet: tx-sender }) ERR_FARMER_NOT_FOUND))
      (farmer-id (get farmer-id farmer-lookup))
      (farmer (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (current-stats (default-to { total-harvests: u0, total-yield: u0, last-harvest-block: u0, verified-harvests: u0 } (map-get? farmer-harvest-stats { farmer-id: farmer-id })))
    )
    (asserts! (get verified farmer) ERR_UNAUTHORIZED)
    (asserts! (> yield-amount u0) ERR_INVALID_HARVEST_DATA)
    (map-set harvest-records
      { harvest-id: harvest-id }
      {
        farmer-id: farmer-id,
        crop-type: crop-type,
        yield-amount: yield-amount,
        harvest-block: stacks-block-height,
        season: season,
        verified: false,
        verified-by: none,
        verification-block: none
      }
    )
    (map-set farmer-harvest-index
      { farmer-id: farmer-id, index: (get total-harvests current-stats) }
      { harvest-id: harvest-id }
    )
    (map-set farmer-harvest-stats
      { farmer-id: farmer-id }
      (merge current-stats {
        total-harvests: (+ (get total-harvests current-stats) u1),
        total-yield: (+ (get total-yield current-stats) yield-amount),
        last-harvest-block: stacks-block-height
      })
    )
    (var-set next-harvest-id (+ harvest-id u1))
    (ok harvest-id)
  )
)

(define-public (verify-harvest (harvest-id uint))
  (let
    (
      (harvest (unwrap! (map-get? harvest-records { harvest-id: harvest-id }) ERR_HARVEST_NOT_FOUND))
      (farmer-id (get farmer-id harvest))
      (current-stats (unwrap! (map-get? farmer-harvest-stats { farmer-id: farmer-id }) ERR_FARMER_NOT_FOUND))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) is-authorized) ERR_UNAUTHORIZED)
    (asserts! (not (get verified harvest)) ERR_INVALID_STATUS)
    (map-set harvest-records
      { harvest-id: harvest-id }
      (merge harvest {
        verified: true,
        verified-by: (some tx-sender),
        verification-block: (some stacks-block-height)
      })
    )
    (map-set farmer-harvest-stats
      { farmer-id: farmer-id }
      (merge current-stats {
        verified-harvests: (+ (get verified-harvests current-stats) u1)
      })
    )
    (ok true)
  )
)

(define-read-only (get-harvest-record (harvest-id uint))
  (map-get? harvest-records { harvest-id: harvest-id })
)

(define-read-only (get-farmer-harvest-stats (farmer-id uint))
  (map-get? farmer-harvest-stats { farmer-id: farmer-id })
)

(define-read-only (get-farmer-harvest-by-index (farmer-id uint) (index uint))
  (match (map-get? farmer-harvest-index { farmer-id: farmer-id, index: index })
    idx-record (map-get? harvest-records { harvest-id: (get harvest-id idx-record) })
    none
  )
)

(define-map harvest-proofs
  { harvest-id: uint }
  {
    doc-hash: (buff 32),
    uploader: principal,
    uploaded-block: uint,
    verified: bool,
    verified-by: (optional principal),
    verification-block: (optional uint)
  }
)

(define-public (add-harvest-proof (harvest-id uint) (doc-hash (buff 32)))
  (let
    (
      (harvest (unwrap! (map-get? harvest-records { harvest-id: harvest-id }) ERR_HARVEST_NOT_FOUND))
      (owner (unwrap! (map-get? farmer-wallet-to-id { wallet: tx-sender }) ERR_FARMER_NOT_FOUND))
      (existing (map-get? harvest-proofs { harvest-id: harvest-id }))
    )
    (asserts! (is-eq (get farmer-id harvest) (get farmer-id owner)) ERR_UNAUTHORIZED)
    (asserts! (is-none existing) ERR_PROOF_ALREADY_EXISTS)
    (map-set harvest-proofs
      { harvest-id: harvest-id }
      {
        doc-hash: doc-hash,
        uploader: tx-sender,
        uploaded-block: stacks-block-height,
        verified: false,
        verified-by: none,
        verification-block: none
      }
    )
    (ok true)
  )
)

(define-public (verify-harvest-proof (harvest-id uint))
  (let
    (
      (proof (unwrap! (map-get? harvest-proofs { harvest-id: harvest-id }) ERR_PROOF_NOT_FOUND))
      (is-authorized (default-to false (get authorized (map-get? authorized-verifiers { verifier: tx-sender }))))
    )
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) is-authorized) ERR_UNAUTHORIZED)
    (asserts! (not (get verified proof)) ERR_INVALID_STATUS)
    (map-set harvest-proofs
      { harvest-id: harvest-id }
      (merge proof {
        verified: true,
        verified-by: (some tx-sender),
        verification-block: (some stacks-block-height)
      })
    )
    (ok true)
  )
)

(define-read-only (get-harvest-proof (harvest-id uint))
  (map-get? harvest-proofs { harvest-id: harvest-id })
)

(define-read-only (is-harvest-proof-verified (harvest-id uint))
  (match (map-get? harvest-proofs { harvest-id: harvest-id })
    proof (get verified proof)
    false
  )
)