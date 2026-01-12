;; Green Energy Cooperative DAO Smart Contract
;; 
;; A decentralized platform for collective investment in renewable energy projects.
;; Enables community members to purchase fractional ownership in solar, wind, hydro,
;; and biomass facilities through tokenized shares. Shareholders receive automated
;; revenue distributions proportional to their stake and participate in democratic
;; governance of asset operations, maintenance decisions, and capital allocation.

;; Contract administrator address
(define-constant contract-administrator tx-sender)

;; Minimum total project valuation required for registration
(define-constant min-project-valuation u1000000)

;; Precision multiplier for voting power calculations (6 decimals)
(define-constant vote-weight-precision u1000000)

;; Percentage of votes required for proposal approval (75%)
(define-constant required-approval-percent u75)

;; Block interval for scheduled maintenance reviews
(define-constant maintenance-check-interval u144)

;; Maximum number of assets that can be registered
(define-constant max-registry-size u1000000)

;; Authorization and access control errors
(define-constant ERR-UNAUTHORIZED-ACCESS (err u401))
(define-constant ERR-INSUFFICIENT-VOTING-POWER (err u405))

;; Asset registration and management errors
(define-constant ERR-ASSET-ALREADY-REGISTERED (err u402))
(define-constant ERR-INVALID-INVESTMENT (err u403))
(define-constant ERR-ASSET-NOT-FOUND (err u404))
(define-constant ERR-INSUFFICIENT-SHARES (err u405))
(define-constant ERR-TRANSFER-FAILED (err u406))
(define-constant ERR-RECORD-NOT-FOUND (err u407))
(define-constant ERR-INVALID-ASSET-NAME (err u408))
(define-constant ERR-UNSUPPORTED-ENERGY-TYPE (err u409))
(define-constant ERR-INVALID-RECIPIENT (err u410))
(define-constant ERR-SELF-TRANSFER-NOT-ALLOWED (err u411))
(define-constant ERR-ZERO-SHARES (err u412))
(define-constant ERR-INVALID-ASSET-STATE (err u416))
(define-constant ERR-INVALID-ASSET-IDENTIFIER (err u418))

;; Governance and voting errors
(define-constant ERR-PROPOSAL-ACTIVE (err u413))
(define-constant ERR-VOTING-PERIOD-ENDED (err u414))
(define-constant ERR-ALREADY-VOTED (err u415))
(define-constant ERR-QUORUM-NOT-MET (err u417))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u419))
(define-constant ERR-INVALID-DESCRIPTION (err u420))
(define-constant ERR-INVALID-FUNDING-REQUEST (err u421))

;; Trait definition for renewable energy asset operations
(define-trait renewable-asset-operations
  (
    (transfer-ownership (uint principal uint) (response bool uint))
    (claim-revenue (uint) (response uint uint))
  )
)

;; Primary registry storing all renewable energy project information
;; Contains project metadata, share allocation, revenue tracking, and geographic data
(define-map project-registry
    { project-identifier: uint }
    {
        project-name: (string-ascii 50),
        energy-source-type: (string-ascii 20),
        total-share-supply: uint,
        shares-available-for-purchase: uint,
        price-per-share: uint,
        total-accumulated-revenue: uint,
        revenue-allocated-per-share: uint,
        operational-status: (string-ascii 10),
        registration-block-height: uint,
        last-update-block-height: uint,
        geographic-location: {
            latitude-coordinate: int,
            longitude-coordinate: int
        }
    }
)

;; Tracks individual shareholder positions across all energy projects
;; Records share ownership, dividend claims, and voting authority
(define-map investor-holdings
    { project-identifier: uint, investor-address: principal }
    {
        owned-share-quantity: uint,
        total-claimed-dividends: uint,
        last-dividend-claim-block: uint,
        calculated-voting-weight: uint
    }
)

;; Operational and production metrics for each energy facility
;; Monitors energy output, maintenance expenses, efficiency, and environmental impact
(define-map production-metrics
    { project-identifier: uint }
    {
        total-energy-output: uint,
        cumulative-operating-hours: uint,
        total-maintenance-expenses: uint,
        current-efficiency-rating: uint,
        carbon-emissions-offset: uint,
        maximum-generation-capacity: uint,
        return-on-investment: uint
    }
)

;; Governance framework configuration for each asset
;; Defines voting thresholds, participation requirements, and decision timeframes
(define-map voting-parameters
    { project-identifier: uint }
    {
        minimum-quorum-percent: uint,
        voting-duration-blocks: uint,
        approval-threshold-percent: uint,
        execution-timelock-blocks: uint
    }
)

;; Community governance proposal tracking system
;; Stores proposal details, vote tallies, and execution status
(define-map governance-proposals
    { project-identifier: uint, proposal-number: uint }
    {
        proposal-creator: principal,
        proposal-category: (string-ascii 20),
        proposal-description: (string-ascii 500),
        funding-amount-requested: uint,
        affirmative-votes: uint,
        negative-votes: uint,
        current-status: (string-ascii 10),
        submission-block-height: uint,
        voting-deadline-block: uint,
        timelock-duration-blocks: uint,
        quorum-achieved: bool
    }
)

;; Sequential identifier generator for new projects
(define-data-var current-project-id uint u0)

;; Sequential identifier generator for new proposals
(define-data-var current-proposal-id uint u0)

;; Counter for maintenance cycle tracking
(define-data-var maintenance-cycle-counter uint u0)

;; Ensures project name is valid and within character constraints
(define-private (is-valid-project-name (project-name (string-ascii 50)))
    (let ((name-character-count (len project-name)))
        (and 
            (> name-character-count u0)
            (<= name-character-count u50)
            (not (is-eq project-name "")))))

;; Verifies the energy source type is supported by the platform
(define-private (is-supported-energy-type (energy-source (string-ascii 20)))
    (or 
        (is-eq energy-source "solar")
        (is-eq energy-source "wind")
        (is-eq energy-source "hydro")
        (is-eq energy-source "biomass")))

;; Validates recipient address for share transfer operations
(define-private (is-valid-transfer-recipient (recipient-address principal))
    (and
        (not (is-eq recipient-address tx-sender))
        (not (is-eq recipient-address (as-contract tx-sender)))))

;; Computes voting power as a percentage of total share supply
(define-private (compute-voting-power (share-amount uint) (total-share-supply uint))
    (/ (* share-amount vote-weight-precision) total-share-supply))

;; Confirms project exists in registry and has valid identifier
(define-private (project-is-registered (project-identifier uint))
    (and
        (> project-identifier u0)
        (<= project-identifier (var-get current-project-id))
        (<= project-identifier max-registry-size)
        (is-some (map-get? project-registry { project-identifier: project-identifier }))))

;; Ensures proposal category meets formatting requirements
(define-private (is-valid-proposal-category (category-text (string-ascii 20)))
    (let ((category-length (len category-text)))
        (and 
            (> category-length u0)
            (<= category-length u20))))

;; Validates proposal description meets length constraints
(define-private (is-valid-proposal-description (description-text (string-ascii 500)))
    (let ((description-length (len description-text)))
        (and 
            (> description-length u0)
            (<= description-length u500))))

;; Creates a new renewable energy project entry in the cooperative
;; Initializes project with share structure, pricing model, governance framework, and location
;; Returns unique project identifier upon successful registration
(define-public (create-renewable-project 
    (project-name (string-ascii 50))
    (energy-source-type (string-ascii 20))
    (total-share-supply uint)
    (price-per-share uint)
    (latitude-coordinate int)
    (longitude-coordinate int))
    (let ((new-project-id (+ (var-get current-project-id) u1)))
        (asserts! (is-valid-project-name project-name) ERR-INVALID-ASSET-NAME)
        (asserts! (is-supported-energy-type energy-source-type) ERR-UNSUPPORTED-ENERGY-TYPE)
        (asserts! (> total-share-supply u0) ERR-INVALID-INVESTMENT)
        (asserts! (> price-per-share u0) ERR-INVALID-INVESTMENT)
        (asserts! (>= (* price-per-share total-share-supply) min-project-valuation) ERR-INVALID-INVESTMENT)

        (begin
            (map-set project-registry
                { project-identifier: new-project-id }
                {
                    project-name: project-name,
                    energy-source-type: energy-source-type,
                    total-share-supply: total-share-supply,
                    shares-available-for-purchase: total-share-supply,
                    price-per-share: price-per-share,
                    total-accumulated-revenue: u0,
                    revenue-allocated-per-share: u0,
                    operational-status: "proposed",
                    registration-block-height: block-height,
                    last-update-block-height: block-height,
                    geographic-location: {
                        latitude-coordinate: latitude-coordinate,
                        longitude-coordinate: longitude-coordinate
                    }
                })
            (map-set production-metrics
                { project-identifier: new-project-id }
                {
                    total-energy-output: u0,
                    cumulative-operating-hours: u0,
                    total-maintenance-expenses: u0,
                    current-efficiency-rating: u100,
                    carbon-emissions-offset: u0,
                    maximum-generation-capacity: u0,
                    return-on-investment: u0
                })
            (map-set voting-parameters
                { project-identifier: new-project-id }
                {
                    minimum-quorum-percent: u50,
                    voting-duration-blocks: u144,
                    approval-threshold-percent: u75,
                    execution-timelock-blocks: u72
                })
            (var-set current-project-id new-project-id)
            (ok new-project-id))))

;; Acquires ownership shares in a specified renewable energy project
;; Transfers payment and allocates shares with corresponding voting rights to investor
;; Returns success confirmation after completing the investment transaction
(define-public (acquire-project-shares (project-identifier uint) (desired-share-quantity uint))
    (begin
        (asserts! (project-is-registered project-identifier) ERR-INVALID-ASSET-IDENTIFIER)
        
        (let ((project-data (unwrap! (map-get? project-registry { project-identifier: project-identifier })
                          ERR-ASSET-NOT-FOUND))
              (current-holdings (default-to 
                                {
                                    owned-share-quantity: u0, 
                                    total-claimed-dividends: u0,
                                    last-dividend-claim-block: block-height,
                                    calculated-voting-weight: u0
                                }
                                (map-get? investor-holdings 
                                    { project-identifier: project-identifier, investor-address: tx-sender }))))
            (asserts! (> desired-share-quantity u0) ERR-ZERO-SHARES)
            (asserts! (<= desired-share-quantity (get shares-available-for-purchase project-data)) 
                     ERR-INSUFFICIENT-SHARES)
            (asserts! (is-eq (get operational-status project-data) "active") ERR-INVALID-ASSET-STATE)

            (let ((total-payment-amount (* desired-share-quantity (get price-per-share project-data)))
                  (updated-voting-weight (compute-voting-power 
                                    (+ desired-share-quantity (get owned-share-quantity current-holdings))
                                    (get total-share-supply project-data))))
                (begin
                    (try! (stx-transfer? total-payment-amount tx-sender (as-contract tx-sender)))
                    (map-set project-registry
                        { project-identifier: project-identifier }
                        (merge project-data {
                            shares-available-for-purchase: (- (get shares-available-for-purchase project-data) desired-share-quantity),
                            last-update-block-height: block-height
                        }))
                    (map-set investor-holdings
                        { project-identifier: project-identifier, investor-address: tx-sender }
                        {
                            owned-share-quantity: (+ (get owned-share-quantity current-holdings) desired-share-quantity),
                            total-claimed-dividends: (get total-claimed-dividends current-holdings),
                            last-dividend-claim-block: (get last-dividend-claim-block current-holdings),
                            calculated-voting-weight: updated-voting-weight
                        })
                    (ok true))))))

;; Allocates energy production revenue to a project's shareholder pool
;; Administrator function for distributing earnings from electricity sales
;; Updates revenue pools and calculates per-share dividend allocation
(define-public (allocate-project-revenue (project-identifier uint) (revenue-distribution-amount uint))
    (begin
        (asserts! (project-is-registered project-identifier) ERR-INVALID-ASSET-IDENTIFIER)
        
        (let ((project-data (unwrap! (map-get? project-registry { project-identifier: project-identifier })
                          ERR-ASSET-NOT-FOUND)))
            (begin
                (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
                (asserts! (> revenue-distribution-amount u0) ERR-INVALID-INVESTMENT)
                (try! (stx-transfer? revenue-distribution-amount tx-sender (as-contract tx-sender)))

                (let ((updated-total-revenue (+ (get total-accumulated-revenue project-data) revenue-distribution-amount))
                      (updated-revenue-per-share (/ updated-total-revenue (get total-share-supply project-data))))
                    (map-set project-registry
                        { project-identifier: project-identifier }
                        (merge project-data {
                            total-accumulated-revenue: updated-total-revenue,
                            revenue-allocated-per-share: updated-revenue-per-share,
                            last-update-block-height: block-height
                        }))
                    (ok true))))))

;; Initiates a new governance proposal for community consideration
;; Submits proposal with category classification, detailed description, and budget request
;; Requires minimum voting power threshold to prevent proposal spam
(define-public (submit-governance-proposal 
    (project-identifier uint)
    (proposal-category (string-ascii 20))
    (proposal-description (string-ascii 500))
    (budget-request uint))
    (begin
        (asserts! (project-is-registered project-identifier) ERR-INVALID-ASSET-IDENTIFIER)
        (asserts! (is-valid-proposal-category proposal-category) ERR-INVALID-PROPOSAL-TYPE)
        (asserts! (is-valid-proposal-description proposal-description) ERR-INVALID-DESCRIPTION)
        (asserts! (or (is-eq budget-request u0) (> budget-request u0)) ERR-INVALID-FUNDING-REQUEST)
        
        (let ((new-proposal-number (+ (var-get current-proposal-id) u1))
              (governance-config (unwrap! (map-get? voting-parameters { project-identifier: project-identifier })
                                ERR-ASSET-NOT-FOUND))
              (investor-position (unwrap! (map-get? investor-holdings 
                                        { project-identifier: project-identifier, investor-address: tx-sender })
                                      ERR-UNAUTHORIZED-ACCESS)))
            (begin
                (asserts! (>= (get calculated-voting-weight investor-position) 
                             (/ vote-weight-precision u20))
                         ERR-INSUFFICIENT-VOTING-POWER)

                (map-set governance-proposals
                    { project-identifier: project-identifier, proposal-number: new-proposal-number }
                    {
                        proposal-creator: tx-sender,
                        proposal-category: proposal-category,
                        proposal-description: proposal-description,
                        funding-amount-requested: budget-request,
                        affirmative-votes: u0,
                        negative-votes: u0,
                        current-status: "active",
                        submission-block-height: block-height,
                        voting-deadline-block: (+ block-height (get voting-duration-blocks governance-config)),
                        timelock-duration-blocks: (get execution-timelock-blocks governance-config),
                        quorum-achieved: false
                    })
                (var-set current-proposal-id new-proposal-number)
                (ok new-proposal-number)))))

;; Retrieves comprehensive information about a specific energy project
;; Returns complete project metadata including financial and operational data
(define-read-only (fetch-project-information (project-identifier uint))
    (if (project-is-registered project-identifier)
        (map-get? project-registry { project-identifier: project-identifier })
        none))

;; Retrieves investor's ownership position in a specific project
;; Returns share holdings, dividend history, and voting power
(define-read-only (fetch-investor-position (project-identifier uint) (investor-address principal))
    (if (project-is-registered project-identifier)
        (map-get? investor-holdings { project-identifier: project-identifier, investor-address: investor-address })
        none))

;; Retrieves operational performance data for an energy facility
;; Returns production statistics, efficiency metrics, and environmental impact
(define-read-only (fetch-production-statistics (project-identifier uint))
    (if (project-is-registered project-identifier)
        (map-get? production-metrics { project-identifier: project-identifier })
        none))

;; Retrieves governance configuration for a project
;; Returns voting rules, quorum requirements, and approval thresholds
(define-read-only (fetch-governance-configuration (project-identifier uint))
    (if (project-is-registered project-identifier)
        (map-get? voting-parameters { project-identifier: project-identifier })
        none))

;; Retrieves details of a specific community governance proposal
;; Returns proposal information including vote counts and execution status
(define-read-only (fetch-proposal-information 
    (project-identifier uint)
    (proposal-number uint))
    (if (project-is-registered project-identifier)
        (map-get? governance-proposals { project-identifier: project-identifier, proposal-number: proposal-number })
        none))