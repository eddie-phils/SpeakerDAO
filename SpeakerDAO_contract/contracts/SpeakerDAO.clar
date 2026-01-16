;; title: SpeakerDAO
;; version: 1.0.0
;; summary: Community governance contract for event programming and speaker selection
;; description: Enables transparent proposal voting and weighted participant participation for speaker selection

;; traits
;;

;; token definitions
;;

;; -----------------------------------------------------------------------------
;; Constants
;; -----------------------------------------------------------------------------

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u103))
(define-constant ERR-PROPOSAL-EXPIRED (err u104))
(define-constant ERR-PROPOSAL-ACTIVE (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INVALID-WEIGHT (err u107))
(define-constant ERR-INVALID-DURATION (err u108))
(define-constant ERR-PROPOSAL-NOT-ENDED (err u109))
(define-constant ERR-ALREADY-EXECUTED (err u110))
(define-constant ERR-QUORUM-NOT-REACHED (err u111))

;; Configuration constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-VOTING-DURATION u144)     ;; ~1 day in blocks (assuming 10 min blocks)
(define-constant MAX-VOTING-DURATION u4320)    ;; ~30 days in blocks
(define-constant MIN-WEIGHT u1)
(define-constant MAX-WEIGHT u100)
(define-constant QUORUM-PERCENTAGE u25)        ;; 25% of total voting power must participate

;; -----------------------------------------------------------------------------
;; Data Variables
;; -----------------------------------------------------------------------------

;; Proposal counter for unique IDs
(define-data-var proposal-counter uint u0)

;; Total members count
(define-data-var total-members uint u0)

;; Total voting power across all members
(define-data-var total-voting-power uint u0)

;; -----------------------------------------------------------------------------
;; Data Maps
;; -----------------------------------------------------------------------------

;; Member registry with voting weight
(define-map members
    principal
    {
        weight: uint,
        joined-at: uint,
        is-active: bool
    }
)

;; Proposals for speaker selection
(define-map proposals
    uint
    {
        proposer: principal,
        speaker-name: (string-utf8 100),
        speaker-topic: (string-utf8 200),
        description: (string-utf8 500),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-votes-cast: uint,
        is-executed: bool,
        is-approved: bool
    }
)

;; Vote tracking per proposal per member
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote: bool,
        weight: uint,
        voted-at: uint
    }
)

;; Admins who can add/remove members
(define-map admins principal bool)

;; -----------------------------------------------------------------------------
;; Private Functions
;; -----------------------------------------------------------------------------

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is admin
(define-private (is-admin (caller principal))
    (or (is-eq caller CONTRACT-OWNER) (default-to false (map-get? admins caller)))
)

;; Check if caller is a member
(define-private (is-member (caller principal))
    (match (map-get? members caller)
        member (get is-active member)
        false
    )
)

;; Get member weight (returns 0 if not a member)
(define-private (get-member-weight (member-address principal))
    (match (map-get? members member-address)
        member (if (get is-active member) (get weight member) u0)
        u0
    )
)

;; Calculate if quorum is reached
(define-private (quorum-reached (total-votes uint))
    (let (
        (current-total-power (var-get total-voting-power))
        (required-votes (/ (* current-total-power QUORUM-PERCENTAGE) u100))
    )
        (>= total-votes required-votes)
    )
)

;; -----------------------------------------------------------------------------
;; Public Functions - Admin
;; -----------------------------------------------------------------------------

;; Add a new admin (owner only)
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set admins new-admin true))
    )
)

;; Remove an admin (owner only)
(define-public (remove-admin (admin-to-remove principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (ok (map-delete admins admin-to-remove))
    )
)

;; Add a new member with voting weight (admin only)
(define-public (add-member (new-member principal) (weight uint))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? members new-member)) ERR-ALREADY-MEMBER)
        (asserts! (and (>= weight MIN-WEIGHT) (<= weight MAX-WEIGHT)) ERR-INVALID-WEIGHT)

        (map-set members new-member {
            weight: weight,
            joined-at: stacks-block-height,
            is-active: true
        })
        (var-set total-members (+ (var-get total-members) u1))
        (var-set total-voting-power (+ (var-get total-voting-power) weight))
        (ok true)
    )
)

;; Update member weight (admin only)
(define-public (update-member-weight (member-address principal) (new-weight uint))
    (let (
        (member-data (unwrap! (map-get? members member-address) ERR-NOT-MEMBER))
        (old-weight (get weight member-data))
    )
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active member-data) ERR-NOT-MEMBER)
        (asserts! (and (>= new-weight MIN-WEIGHT) (<= new-weight MAX-WEIGHT)) ERR-INVALID-WEIGHT)

        (map-set members member-address (merge member-data { weight: new-weight }))
        (var-set total-voting-power (+ (- (var-get total-voting-power) old-weight) new-weight))
        (ok true)
    )
)

;; Deactivate a member (admin only)
(define-public (deactivate-member (member-address principal))
    (let (
        (member-data (unwrap! (map-get? members member-address) ERR-NOT-MEMBER))
    )
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active member-data) ERR-NOT-MEMBER)

        (map-set members member-address (merge member-data { is-active: false }))
        (var-set total-members (- (var-get total-members) u1))
        (var-set total-voting-power (- (var-get total-voting-power) (get weight member-data)))
        (ok true)
    )
)

;; Reactivate a member (admin only)
(define-public (reactivate-member (member-address principal))
    (let (
        (member-data (unwrap! (map-get? members member-address) ERR-NOT-MEMBER))
    )
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-active member-data)) ERR-ALREADY-MEMBER)

        (map-set members member-address (merge member-data { is-active: true }))
        (var-set total-members (+ (var-get total-members) u1))
        (var-set total-voting-power (+ (var-get total-voting-power) (get weight member-data)))
        (ok true)
    )
)

;; -----------------------------------------------------------------------------
;; Public Functions - Proposals
;; -----------------------------------------------------------------------------

;; Create a new speaker proposal (members only)
(define-public (create-proposal
    (speaker-name (string-utf8 100))
    (speaker-topic (string-utf8 200))
    (description (string-utf8 500))
    (voting-duration uint)
)
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
        (start-block stacks-block-height)
        (end-block (+ stacks-block-height voting-duration))
    )
        (asserts! (is-member tx-sender) ERR-NOT-MEMBER)
        (asserts! (and (>= voting-duration MIN-VOTING-DURATION) (<= voting-duration MAX-VOTING-DURATION)) ERR-INVALID-DURATION)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            speaker-name: speaker-name,
            speaker-topic: speaker-topic,
            description: description,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            total-votes-cast: u0,
            is-executed: false,
            is-approved: false
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal (members only)
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (voter-weight (get-member-weight tx-sender))
    )
        (asserts! (is-member tx-sender) ERR-NOT-MEMBER)
        (asserts! (> voter-weight u0) ERR-NOT-MEMBER)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (>= stacks-block-height (get start-block proposal)) ERR-PROPOSAL-ACTIVE)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            {
                vote: vote-for,
                weight: voter-weight,
                voted-at: stacks-block-height
            }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) voter-weight) (get votes-for proposal)),
                votes-against: (if (not vote-for) (+ (get votes-against proposal) voter-weight) (get votes-against proposal)),
                total-votes-cast: (+ (get total-votes-cast proposal) voter-weight)
            })
        )

        (ok true)
    )
)

;; Execute/finalize a proposal after voting ends
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (has-quorum (quorum-reached (get total-votes-cast proposal)))
        (is-approved (and has-quorum (> (get votes-for proposal) (get votes-against proposal))))
    )
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ENDED)
        (asserts! (not (get is-executed proposal)) ERR-ALREADY-EXECUTED)
        (asserts! has-quorum ERR-QUORUM-NOT-REACHED)

        (map-set proposals proposal-id
            (merge proposal {
                is-executed: true,
                is-approved: is-approved
            })
        )

        (ok is-approved)
    )
)

;; -----------------------------------------------------------------------------
;; Read-Only Functions
;; -----------------------------------------------------------------------------

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member details
(define-read-only (get-member (member-address principal))
    (map-get? members member-address)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if address is admin
(define-read-only (check-is-admin (address principal))
    (is-admin address)
)

;; Check if address is member
(define-read-only (check-is-member (address principal))
    (is-member address)
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total members count
(define-read-only (get-total-members)
    (var-get total-members)
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (var-get total-voting-power)
)

;; Check if proposal is active (voting in progress)
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (not (get is-executed proposal))
        )
        false
    )
)

;; Get proposal vote summary
(define-read-only (get-vote-summary (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (some {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes-cast: (get total-votes-cast proposal),
            quorum-reached: (quorum-reached (get total-votes-cast proposal)),
            is-passing: (> (get votes-for proposal) (get votes-against proposal))
        })
        none
    )
)

;; Get required quorum votes
(define-read-only (get-required-quorum)
    (/ (* (var-get total-voting-power) QUORUM-PERCENTAGE) u100)
)

;; Check if user has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)
