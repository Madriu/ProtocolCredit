;; title: ProtocolCredit
;; version: 1.0.0
;; summary: Financial protocol-specific credibility contract
;; description: Tracks interaction history, liquidation events, and participant default patterns with dynamic risk scoring

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-score (err u105))

;; Risk score thresholds
(define-constant risk-score-excellent u900)
(define-constant risk-score-good u700)
(define-constant risk-score-fair u500)
(define-constant risk-score-poor u300)

;; data vars
(define-data-var protocol-status bool true)
(define-data-var total-participants uint u0)
(define-data-var total-liquidations uint u0)
(define-data-var total-defaults uint u0)

;; data maps

;; Participant credibility profile
(define-map participant-profiles
    principal
    {
        risk-score: uint,
        total-interactions: uint,
        successful-interactions: uint,
        failed-interactions: uint,
        total-volume: uint,
        liquidation-count: uint,
        default-count: uint,
        last-interaction-block: uint,
        registration-block: uint,
        is-active: bool
    }
)

;; Interaction history
(define-map interaction-history
    {participant: principal, interaction-id: uint}
    {
        interaction-type: (string-ascii 50),
        amount: uint,
        success: bool,
        block-height: uint,
        timestamp: uint
    }
)

;; Interaction counter per participant
(define-map participant-interaction-count principal uint)

;; Liquidation events
(define-map liquidation-events
    {participant: principal, liquidation-id: uint}
    {
        liquidated-amount: uint,
        collateral-seized: uint,
        block-height: uint,
        recovery-rate: uint
    }
)

;; Liquidation counter per participant
(define-map participant-liquidation-count principal uint)

;; Default events
(define-map default-events
    {participant: principal, default-id: uint}
    {
        default-amount: uint,
        default-type: (string-ascii 50),
        block-height: uint,
        resolved: bool
    }
)

;; Default counter per participant
(define-map participant-default-count principal uint)

;; Protocol whitelist for authorized protocols
(define-map authorized-protocols principal bool)

;; public functions

;; Register a new participant
(define-public (register-participant)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-eq (var-get protocol-status) true) err-unauthorized)
        (asserts! (is-none (map-get? participant-profiles caller)) err-already-exists)

        (map-set participant-profiles caller {
            risk-score: u800,
            total-interactions: u0,
            successful-interactions: u0,
            failed-interactions: u0,
            total-volume: u0,
            liquidation-count: u0,
            default-count: u0,
            last-interaction-block: stacks-block-height,
            registration-block: stacks-block-height,
            is-active: true
        })

        (map-set participant-interaction-count caller u0)
        (map-set participant-liquidation-count caller u0)
        (map-set participant-default-count caller u0)

        (var-set total-participants (+ (var-get total-participants) u1))
        (ok true)
    )
)

;; Record an interaction
(define-public (record-interaction (participant principal) (interaction-type (string-ascii 50)) (amount uint) (success bool))
    (let
        (
            (profile (unwrap! (map-get? participant-profiles participant) err-not-found))
            (interaction-count (default-to u0 (map-get? participant-interaction-count participant)))
            (new-interaction-id (+ interaction-count u1))
        )
        (asserts! (is-eq (var-get protocol-status) true) err-unauthorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (get is-active profile) err-unauthorized)

        ;; Record interaction
        (map-set interaction-history
            {participant: participant, interaction-id: new-interaction-id}
            {
                interaction-type: interaction-type,
                amount: amount,
                success: success,
                block-height: stacks-block-height,
                timestamp: stacks-block-height
            }
        )

        ;; Update participant profile
        (map-set participant-profiles participant
            (merge profile {
                total-interactions: (+ (get total-interactions profile) u1),
                successful-interactions: (if success
                    (+ (get successful-interactions profile) u1)
                    (get successful-interactions profile)),
                failed-interactions: (if success
                    (get failed-interactions profile)
                    (+ (get failed-interactions profile) u1)),
                total-volume: (+ (get total-volume profile) amount),
                last-interaction-block: stacks-block-height,
                risk-score: (calculate-risk-score participant profile success)
            })
        )

        (map-set participant-interaction-count participant new-interaction-id)
        (ok new-interaction-id)
    )
)

;; Record a liquidation event
(define-public (record-liquidation (participant principal) (liquidated-amount uint) (collateral-seized uint))
    (let
        (
            (profile (unwrap! (map-get? participant-profiles participant) err-not-found))
            (liquidation-count (default-to u0 (map-get? participant-liquidation-count participant)))
            (new-liquidation-id (+ liquidation-count u1))
            (recovery-rate (if (> liquidated-amount u0)
                (/ (* collateral-seized u100) liquidated-amount)
                u0))
        )
        (asserts! (is-eq (var-get protocol-status) true) err-unauthorized)
        (asserts! (> liquidated-amount u0) err-invalid-amount)
        (asserts! (get is-active profile) err-unauthorized)

        ;; Record liquidation
        (map-set liquidation-events
            {participant: participant, liquidation-id: new-liquidation-id}
            {
                liquidated-amount: liquidated-amount,
                collateral-seized: collateral-seized,
                block-height: stacks-block-height,
                recovery-rate: recovery-rate
            }
        )

        ;; Update participant profile
        (map-set participant-profiles participant
            (merge profile {
                liquidation-count: (+ (get liquidation-count profile) u1),
                risk-score: (penalty-for-liquidation (get risk-score profile))
            })
        )

        (map-set participant-liquidation-count participant new-liquidation-id)
        (var-set total-liquidations (+ (var-get total-liquidations) u1))
        (ok new-liquidation-id)
    )
)

;; Record a default event
(define-public (record-default (participant principal) (default-amount uint) (default-type (string-ascii 50)))
    (let
        (
            (profile (unwrap! (map-get? participant-profiles participant) err-not-found))
            (default-count (default-to u0 (map-get? participant-default-count participant)))
            (new-default-id (+ default-count u1))
        )
        (asserts! (is-eq (var-get protocol-status) true) err-unauthorized)
        (asserts! (> default-amount u0) err-invalid-amount)
        (asserts! (get is-active profile) err-unauthorized)

        ;; Record default
        (map-set default-events
            {participant: participant, default-id: new-default-id}
            {
                default-amount: default-amount,
                default-type: default-type,
                block-height: stacks-block-height,
                resolved: false
            }
        )

        ;; Update participant profile
        (map-set participant-profiles participant
            (merge profile {
                default-count: (+ (get default-count profile) u1),
                risk-score: (penalty-for-default (get risk-score profile))
            })
        )

        (map-set participant-default-count participant new-default-id)
        (var-set total-defaults (+ (var-get total-defaults) u1))
        (ok new-default-id)
    )
)

;; Resolve a default event
(define-public (resolve-default (participant principal) (default-id uint))
    (let
        (
            (default-event (unwrap! (map-get? default-events {participant: participant, default-id: default-id}) err-not-found))
            (profile (unwrap! (map-get? participant-profiles participant) err-not-found))
        )
        (asserts! (is-eq (var-get protocol-status) true) err-unauthorized)
        (asserts! (not (get resolved default-event)) err-unauthorized)

        ;; Mark default as resolved
        (map-set default-events
            {participant: participant, default-id: default-id}
            (merge default-event {resolved: true})
        )

        ;; Improve risk score slightly
        (map-set participant-profiles participant
            (merge profile {
                risk-score: (reward-for-resolution (get risk-score profile))
            })
        )

        (ok true)
    )
)

;; Deactivate a participant
(define-public (deactivate-participant (participant principal))
    (let
        (
            (profile (unwrap! (map-get? participant-profiles participant) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set participant-profiles participant
            (merge profile {is-active: false})
        )
        (ok true)
    )
)

;; Reactivate a participant
(define-public (reactivate-participant (participant principal))
    (let
        (
            (profile (unwrap! (map-get? participant-profiles participant) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set participant-profiles participant
            (merge profile {is-active: true})
        )
        (ok true)
    )
)

;; Toggle protocol status
(define-public (toggle-protocol-status)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-status (not (var-get protocol-status)))
        (ok (var-get protocol-status))
    )
)

;; read only functions

;; Get participant profile
(define-read-only (get-participant-profile (participant principal))
    (ok (map-get? participant-profiles participant))
)

;; Get risk score
(define-read-only (get-risk-score (participant principal))
    (ok (get risk-score (default-to
        {
            risk-score: u0,
            total-interactions: u0,
            successful-interactions: u0,
            failed-interactions: u0,
            total-volume: u0,
            liquidation-count: u0,
            default-count: u0,
            last-interaction-block: u0,
            registration-block: u0,
            is-active: false
        }
        (map-get? participant-profiles participant))))
)

;; Get risk rating as text
(define-read-only (get-risk-rating (participant principal))
    (let
        (
            (score (unwrap! (get-risk-score participant) err-not-found))
        )
        (ok (if (>= score risk-score-excellent)
            "EXCELLENT"
            (if (>= score risk-score-good)
                "GOOD"
                (if (>= score risk-score-fair)
                    "FAIR"
                    (if (>= score risk-score-poor)
                        "POOR"
                        "CRITICAL")))))
    )
)

;; Get interaction details
(define-read-only (get-interaction (participant principal) (interaction-id uint))
    (ok (map-get? interaction-history {participant: participant, interaction-id: interaction-id}))
)

;; Get liquidation details
(define-read-only (get-liquidation (participant principal) (liquidation-id uint))
    (ok (map-get? liquidation-events {participant: participant, liquidation-id: liquidation-id}))
)

;; Get default details
(define-read-only (get-default (participant principal) (default-id uint))
    (ok (map-get? default-events {participant: participant, default-id: default-id}))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    (ok {
        total-participants: (var-get total-participants),
        total-liquidations: (var-get total-liquidations),
        total-defaults: (var-get total-defaults),
        protocol-active: (var-get protocol-status)
    })
)

;; Get interaction count
(define-read-only (get-interaction-count (participant principal))
    (ok (default-to u0 (map-get? participant-interaction-count participant)))
)

;; Get liquidation count
(define-read-only (get-liquidation-count (participant principal))
    (ok (default-to u0 (map-get? participant-liquidation-count participant)))
)

;; Get default count
(define-read-only (get-default-count (participant principal))
    (ok (default-to u0 (map-get? participant-default-count participant)))
)

;; Check if participant is active
(define-read-only (is-participant-active (participant principal))
    (ok (get is-active (default-to
        {
            risk-score: u0,
            total-interactions: u0,
            successful-interactions: u0,
            failed-interactions: u0,
            total-volume: u0,
            liquidation-count: u0,
            default-count: u0,
            last-interaction-block: u0,
            registration-block: u0,
            is-active: false
        }
        (map-get? participant-profiles participant))))
)

;; private functions

;; Calculate dynamic risk score based on interaction success
(define-private (calculate-risk-score (participant principal) (profile (tuple (risk-score uint) (total-interactions uint) (successful-interactions uint) (failed-interactions uint) (total-volume uint) (liquidation-count uint) (default-count uint) (last-interaction-block uint) (registration-block uint) (is-active bool))) (success bool))
    (let
        (
            (current-score (get risk-score profile))
            (total (get total-interactions profile))
            (successful (get successful-interactions profile))
        )
        (if success
            ;; Reward successful interaction
            (if (< current-score u1000)
                (+ current-score u5)
                u1000)
            ;; Penalize failed interaction
            (if (> current-score u10)
                (- current-score u10)
                u0)
        )
    )
)

;; Apply penalty for liquidation
(define-private (penalty-for-liquidation (current-score uint))
    (if (> current-score u50)
        (- current-score u50)
        u0)
)

;; Apply penalty for default
(define-private (penalty-for-default (current-score uint))
    (if (> current-score u100)
        (- current-score u100)
        u0)
)

;; Reward for resolving default
(define-private (reward-for-resolution (current-score uint))
    (if (< current-score u950)
        (+ current-score u50)
        u1000)
)
