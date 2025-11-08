;; Watershed Restoration Funding Smart Contract
;; This contract manages funding for watershed restoration projects with milestone-based disbursements

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-MILESTONE-NOT-FOUND (err u105))
(define-constant ERR-MILESTONE-ALREADY-COMPLETED (err u106))
(define-constant ERR-PROJECT-NOT-ACTIVE (err u107))
(define-constant ERR-INVALID-STATUS (err u108))
(define-constant ERR-INVALID-MILESTONE-COUNT (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-ALREADY-VOTED (err u111))
(define-constant ERR-VOTING-CLOSED (err u112))
(define-constant ERR-VOTING-STILL-OPEN (err u113))
(define-constant ERR-REFUND-NOT-AVAILABLE (err u114))
(define-constant ERR-NO-CONTRIBUTION (err u115))
(define-constant ERR-INVALID-VOTE (err u116))
(define-constant ERR-INVALID-INPUT (err u117))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Project status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-CANCELLED u3)

;; Voting constants
(define-constant VOTING-PERIOD u1440)
(define-constant VOTE-APPROVE u1)
(define-constant VOTE-REJECT u2)

;; Data variables
(define-data-var project-counter uint u0)

;; Data maps
(define-map projects
    uint
    {
        project-owner: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        total-funding: uint,
        released-funding: uint,
        status: uint,
        milestone-count: uint,
        created-at: uint,
        impact-score: uint,
        total-contributors: uint
    }
)

(define-map milestones
    {project-id: uint, milestone-id: uint}
    {
        description: (string-ascii 200),
        funding-amount: uint,
        completed: bool,
        completed-at: uint,
        verified-by: (optional principal)
    }
)

(define-map project-funders
    {project-id: uint, funder: principal}
    uint
)

(define-map community-votes
    {project-id: uint, voter: principal}
    {
        vote: uint,
        voting-power: uint,
        voted-at: uint
    }
)

(define-map project-voting-stats
    uint
    {
        voting-start: uint,
        voting-end: uint,
        total-approve: uint,
        total-reject: uint,
        voting-active: bool
    }
)

(define-map impact-reports
    {project-id: uint, report-id: uint}
    {
        reporter: principal,
        metrics: (string-ascii 300),
        water-quality-improvement: uint,
        habitat-restoration-area: uint,
        reported-at: uint,
        verified: bool
    }
)

(define-map project-report-counter
    uint
    uint
)

;; Private helper functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-project-owner (project-id uint))
    (match (map-get? projects project-id)
        project (is-eq tx-sender (get project-owner project))
        false
    )
)

(define-private (calculate-voting-power (contribution uint))
    (if (<= contribution u1000000)
        u1
        (if (<= contribution u5000000)
            u2
            (if (<= contribution u10000000)
                u3
                u5
            )
        )
    )
)

(define-private (validate-string-not-empty (str (string-ascii 500)))
    (> (len str) u0)
)

(define-private (validate-project-exists (project-id uint))
    (is-some (map-get? projects project-id))
)

(define-private (validate-milestone-exists (project-id uint) (milestone-id uint))
    (is-some (map-get? milestones {project-id: project-id, milestone-id: milestone-id}))
)

(define-private (validate-report-exists (project-id uint) (report-id uint))
    (is-some (map-get? impact-reports {project-id: project-id, report-id: report-id}))
)

(define-private (validate-uint-range (value uint) (max-value uint))
    (<= value max-value)
)

;; Read-only functions
(define-read-only (get-project (project-id uint))
    (ok (map-get? projects project-id))
)

(define-read-only (get-milestone (project-id uint) (milestone-id uint))
    (ok (map-get? milestones {project-id: project-id, milestone-id: milestone-id}))
)

(define-read-only (get-funder-contribution (project-id uint) (funder principal))
    (ok (default-to u0 (map-get? project-funders {project-id: project-id, funder: funder})))
)

(define-read-only (get-project-counter)
    (ok (var-get project-counter))
)

(define-read-only (get-voting-stats (project-id uint))
    (ok (map-get? project-voting-stats project-id))
)

(define-read-only (get-user-vote (project-id uint) (voter principal))
    (ok (map-get? community-votes {project-id: project-id, voter: voter}))
)

(define-read-only (get-impact-report (project-id uint) (report-id uint))
    (ok (map-get? impact-reports {project-id: project-id, report-id: report-id}))
)

(define-read-only (get-voting-result (project-id uint))
    (let
        (
            (stats (unwrap! (map-get? project-voting-stats project-id) ERR-PROJECT-NOT-FOUND))
        )
        (ok {
            approved: (> (get total-approve stats) (get total-reject stats)),
            approve-votes: (get total-approve stats),
            reject-votes: (get total-reject stats)
        })
    )
)

;; Public functions
(define-public (create-project 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (total-funding uint)
    (milestone-count uint))
    (let
        (
            (new-project-id (+ (var-get project-counter) u1))
        )
        ;; Validate inputs
        (asserts! (validate-string-not-empty title) ERR-INVALID-INPUT)
        (asserts! (validate-string-not-empty description) ERR-INVALID-INPUT)
        (asserts! (> total-funding u0) ERR-INVALID-AMOUNT)
        (asserts! (and (> milestone-count u0) (<= milestone-count u20)) ERR-INVALID-MILESTONE-COUNT)
        
        (map-set projects new-project-id {
            project-owner: tx-sender,
            title: title,
            description: description,
            total-funding: total-funding,
            released-funding: u0,
            status: STATUS-PENDING,
            milestone-count: milestone-count,
            created-at: block-height,
            impact-score: u0,
            total-contributors: u0
        })
        (map-set project-report-counter new-project-id u0)
        (var-set project-counter new-project-id)
        (ok new-project-id)
    )
)

(define-public (add-milestone
    (project-id uint)
    (milestone-id uint)
    (description (string-ascii 200))
    (funding-amount uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-project-owner project-id) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-string-not-empty description) ERR-INVALID-INPUT)
        (asserts! (> funding-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (and (> milestone-id u0) (<= milestone-id (get milestone-count project))) ERR-INVALID-MILESTONE-COUNT)
        
        (map-set milestones {project-id: project-id, milestone-id: milestone-id} {
            description: description,
            funding-amount: funding-amount,
            completed: false,
            completed-at: u0,
            verified-by: none
        })
        (ok true)
    )
)

(define-public (fund-project (project-id uint) (amount uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (current-contribution (default-to u0 (map-get? project-funders {project-id: project-id, funder: tx-sender})))
            (is-new-contributor (is-eq current-contribution u0))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (or (is-eq (get status project) STATUS-PENDING) (is-eq (get status project) STATUS-ACTIVE)) ERR-PROJECT-NOT-ACTIVE)
        
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set project-funders {project-id: project-id, funder: tx-sender} (+ current-contribution amount))
        (if is-new-contributor
            (map-set projects project-id 
                (merge project {total-contributors: (+ (get total-contributors project) u1)}))
            true
        )
        (ok true)
    )
)

(define-public (activate-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status project) STATUS-PENDING) ERR-INVALID-STATUS)
        
        (map-set projects project-id (merge project {status: STATUS-ACTIVE}))
        (ok true)
    )
)

(define-public (complete-milestone (project-id uint) (milestone-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (milestone (unwrap! (map-get? milestones {project-id: project-id, milestone-id: milestone-id}) ERR-MILESTONE-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (validate-milestone-exists project-id milestone-id) ERR-MILESTONE-NOT-FOUND)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status project) STATUS-ACTIVE) ERR-PROJECT-NOT-ACTIVE)
        (asserts! (not (get completed milestone)) ERR-MILESTONE-ALREADY-COMPLETED)
        
        (try! (as-contract (stx-transfer? (get funding-amount milestone) tx-sender (get project-owner project))))
        (map-set milestones {project-id: project-id, milestone-id: milestone-id}
            (merge milestone {
                completed: true,
                completed-at: block-height,
                verified-by: (some tx-sender)
            })
        )
        (map-set projects project-id
            (merge project {
                released-funding: (+ (get released-funding project) (get funding-amount milestone))
            })
        )
        (ok true)
    )
)

(define-public (complete-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status project) STATUS-ACTIVE) ERR-PROJECT-NOT-ACTIVE)
        
        (map-set projects project-id (merge project {status: STATUS-COMPLETED}))
        (ok true)
    )
)

(define-public (cancel-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status project) STATUS-COMPLETED)) ERR-INVALID-STATUS)
        
        (map-set projects project-id (merge project {status: STATUS-CANCELLED}))
        (ok true)
    )
)

(define-public (initiate-community-voting (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status project) STATUS-PENDING) ERR-INVALID-STATUS)
        
        (map-set project-voting-stats project-id {
            voting-start: block-height,
            voting-end: (+ block-height VOTING-PERIOD),
            total-approve: u0,
            total-reject: u0,
            voting-active: true
        })
        (ok true)
    )
)

(define-public (vote-on-project (project-id uint) (vote uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (voting-stats (unwrap! (map-get? project-voting-stats project-id) ERR-PROJECT-NOT-FOUND))
            (contribution (unwrap! (map-get? project-funders {project-id: project-id, funder: tx-sender}) ERR-NO-CONTRIBUTION))
            (voting-power (calculate-voting-power contribution))
            (existing-vote (map-get? community-votes {project-id: project-id, voter: tx-sender}))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (or (is-eq vote VOTE-APPROVE) (is-eq vote VOTE-REJECT)) ERR-INVALID-VOTE)
        (asserts! (get voting-active voting-stats) ERR-VOTING-CLOSED)
        (asserts! (<= block-height (get voting-end voting-stats)) ERR-VOTING-CLOSED)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        
        (map-set community-votes {project-id: project-id, voter: tx-sender} {
            vote: vote,
            voting-power: voting-power,
            voted-at: block-height
        })
        (map-set project-voting-stats project-id
            (merge voting-stats {
                total-approve: (if (is-eq vote VOTE-APPROVE) 
                    (+ (get total-approve voting-stats) voting-power)
                    (get total-approve voting-stats)),
                total-reject: (if (is-eq vote VOTE-REJECT)
                    (+ (get total-reject voting-stats) voting-power)
                    (get total-reject voting-stats))
            })
        )
        (ok true)
    )
)

(define-public (finalize-voting (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (voting-stats (unwrap! (map-get? project-voting-stats project-id) ERR-PROJECT-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= block-height (get voting-end voting-stats)) ERR-VOTING-STILL-OPEN)
        (asserts! (get voting-active voting-stats) ERR-VOTING-CLOSED)
        
        (map-set project-voting-stats project-id (merge voting-stats {voting-active: false}))
        (if (> (get total-approve voting-stats) (get total-reject voting-stats))
            (map-set projects project-id (merge project {status: STATUS-ACTIVE}))
            (map-set projects project-id (merge project {status: STATUS-CANCELLED}))
        )
        (ok true)
    )
)

(define-public (submit-impact-report
    (project-id uint)
    (metrics (string-ascii 300))
    (water-quality-improvement uint)
    (habitat-restoration-area uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (current-report-count (default-to u0 (map-get? project-report-counter project-id)))
            (new-report-id (+ current-report-count u1))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-project-owner project-id) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-string-not-empty metrics) ERR-INVALID-INPUT)
        (asserts! (validate-uint-range water-quality-improvement u100000000) ERR-INVALID-AMOUNT)
        (asserts! (validate-uint-range habitat-restoration-area u100000000) ERR-INVALID-AMOUNT)
        (asserts! (or (is-eq (get status project) STATUS-ACTIVE) (is-eq (get status project) STATUS-COMPLETED)) ERR-PROJECT-NOT-ACTIVE)
        
        (map-set impact-reports {project-id: project-id, report-id: new-report-id} {
            reporter: tx-sender,
            metrics: metrics,
            water-quality-improvement: water-quality-improvement,
            habitat-restoration-area: habitat-restoration-area,
            reported-at: block-height,
            verified: false
        })
        (map-set project-report-counter project-id new-report-id)
        (ok new-report-id)
    )
)

(define-public (verify-impact-report (project-id uint) (report-id uint) (impact-score-increase uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (report (unwrap! (map-get? impact-reports {project-id: project-id, report-id: report-id}) ERR-MILESTONE-NOT-FOUND))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (validate-report-exists project-id report-id) ERR-MILESTONE-NOT-FOUND)
        (asserts! (> report-id u0) ERR-INVALID-INPUT)
        (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get verified report)) ERR-MILESTONE-ALREADY-COMPLETED)
        (asserts! (validate-uint-range impact-score-increase u10000) ERR-INVALID-AMOUNT)
        
        (map-set impact-reports {project-id: project-id, report-id: report-id}
            (merge report {verified: true})
        )
        (map-set projects project-id
            (merge project {
                impact-score: (+ (get impact-score project) impact-score-increase)
            })
        )
        (ok true)
    )
)

(define-public (request-refund (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) ERR-PROJECT-NOT-FOUND))
            (contribution (unwrap! (map-get? project-funders {project-id: project-id, funder: tx-sender}) ERR-NO-CONTRIBUTION))
        )
        ;; Validate inputs
        (asserts! (validate-project-exists project-id) ERR-PROJECT-NOT-FOUND)
        (asserts! (is-eq (get status project) STATUS-CANCELLED) ERR-REFUND-NOT-AVAILABLE)
        (asserts! (> contribution u0) ERR-NO-CONTRIBUTION)
        
        (try! (as-contract (stx-transfer? contribution tx-sender tx-sender)))
        (map-delete project-funders {project-id: project-id, funder: tx-sender})
        (ok true)
    )
)