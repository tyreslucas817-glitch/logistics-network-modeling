;; Logistics Network Simulation Platform  
;; Scenario analysis, optimization algorithms, cost modeling, and recommendation generation

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))

(define-map network-scenarios
    { scenario-id: uint }
    {
        organization: principal,
        scenario-name: (string-ascii 100),
        created-by: principal,
        created-at: uint,
        status: (string-ascii 20)
    }
)

(define-map optimization-results
    { scenario-id: uint }
    {
        algorithm-type: (string-ascii 50),
        efficiency-score: uint,
        processed-by: principal,
        processed-at: uint
    }
)

(define-map cost-models
    { scenario-id: uint, model-type: (string-ascii 50) }
    {
        fixed-costs: uint,
        variable-costs: uint,
        total-costs: uint,
        modeled-by: principal
    }
)

(define-map recommendations
    { recommendation-id: uint }
    {
        scenario-id: uint,
        recommendation-text: (string-ascii 200),
        priority: (string-ascii 20),
        generated-by: principal,
        generated-at: uint
    }
)

(define-map authorized-analysts
    { analyst: principal }
    { active: bool, specialty: (string-ascii 50) }
)

(define-data-var scenario-nonce uint u0)
(define-data-var recommendation-nonce uint u0)

(define-public (create-network-scenario (organization principal) (scenario-name (string-ascii 100)))
    (let
        (
            (scenario-id (+ (var-get scenario-nonce) u1))
            (analyst-info (unwrap! (map-get? authorized-analysts { analyst: tx-sender }) err-unauthorized))
        )
        (asserts! (get active analyst-info) err-unauthorized)
        (map-set network-scenarios
            { scenario-id: scenario-id }
            {
                organization: organization,
                scenario-name: scenario-name,
                created-by: tx-sender,
                created-at: stacks-block-height,
                status: "active"
            }
        )
        (var-set scenario-nonce scenario-id)
        (ok scenario-id)
    )
)

(define-public (run-optimization (scenario-id uint) (algorithm-type (string-ascii 50)) (efficiency-score uint))
    (let
        (
            (scenario (unwrap! (map-get? network-scenarios { scenario-id: scenario-id }) err-not-found))
            (analyst-info (unwrap! (map-get? authorized-analysts { analyst: tx-sender }) err-unauthorized))
        )
        (asserts! (get active analyst-info) err-unauthorized)
        (asserts! (<= efficiency-score u100) err-not-found)
        (map-set optimization-results
            { scenario-id: scenario-id }
            {
                algorithm-type: algorithm-type,
                efficiency-score: efficiency-score,
                processed-by: tx-sender,
                processed-at: stacks-block-height
            }
        )
        (ok true)
    )
)

(define-public (create-cost-model (scenario-id uint) (model-type (string-ascii 50)) (fixed-costs uint) (variable-costs uint))
    (let
        (
            (scenario (unwrap! (map-get? network-scenarios { scenario-id: scenario-id }) err-not-found))
            (analyst-info (unwrap! (map-get? authorized-analysts { analyst: tx-sender }) err-unauthorized))
            (total-costs (+ fixed-costs variable-costs))
        )
        (asserts! (get active analyst-info) err-unauthorized)
        (map-set cost-models
            { scenario-id: scenario-id, model-type: model-type }
            {
                fixed-costs: fixed-costs,
                variable-costs: variable-costs,
                total-costs: total-costs,
                modeled-by: tx-sender
            }
        )
        (ok total-costs)
    )
)

(define-public (generate-recommendation (scenario-id uint) (recommendation-text (string-ascii 200)) (priority (string-ascii 20)))
    (let
        (
            (recommendation-id (+ (var-get recommendation-nonce) u1))
            (scenario (unwrap! (map-get? network-scenarios { scenario-id: scenario-id }) err-not-found))
            (analyst-info (unwrap! (map-get? authorized-analysts { analyst: tx-sender }) err-unauthorized))
        )
        (asserts! (get active analyst-info) err-unauthorized)
        (map-set recommendations
            { recommendation-id: recommendation-id }
            {
                scenario-id: scenario-id,
                recommendation-text: recommendation-text,
                priority: priority,
                generated-by: tx-sender,
                generated-at: stacks-block-height
            }
        )
        (var-set recommendation-nonce recommendation-id)
        (ok recommendation-id)
    )
)

(define-public (add-analyst (analyst principal) (specialty (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-analysts
            { analyst: analyst }
            { active: true, specialty: specialty }
        )
        (ok true)
    )
)

(define-read-only (get-scenario (scenario-id uint))
    (ok (map-get? network-scenarios { scenario-id: scenario-id }))
)

(define-read-only (get-optimization-result (scenario-id uint))
    (ok (map-get? optimization-results { scenario-id: scenario-id }))
)

(define-read-only (get-cost-model (scenario-id uint) (model-type (string-ascii 50)))
    (ok (map-get? cost-models { scenario-id: scenario-id, model-type: model-type }))
)

(define-read-only (get-recommendation (recommendation-id uint))
    (ok (map-get? recommendations { recommendation-id: recommendation-id }))
)

