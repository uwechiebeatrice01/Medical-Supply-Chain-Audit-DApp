(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-batch (err u105))

(define-data-var next-batch-id uint u1)
(define-data-var next-audit-id uint u1)

(define-constant err-invalid-severity (err u106))
(define-constant err-batch-recalled (err u107))
(define-constant err-alert-exists (err u108))

(define-constant err-batch-expired (err u109))
(define-constant err-expiry-config-exists (err u110))
(define-constant warning-threshold-default u144)

(define-data-var next-alert-id uint u1)

(define-map batches
  { batch-id: uint }
  {
    product-name: (string-ascii 100),
    manufacturer: principal,
    quantity: uint,
    manufacture-date: uint,
    expiry-date: uint,
    status: (string-ascii 20),
    current-holder: principal,
    created-at: uint
  }
)

(define-map batch-history
  { batch-id: uint, sequence: uint }
  {
    from-holder: principal,
    to-holder: principal,
    timestamp: uint,
    location: (string-ascii 100),
    temperature: int,
    notes: (string-ascii 200)
  }
)

(define-map batch-sequence-counter
  { batch-id: uint }
  { count: uint }
)

(define-map audits
  { audit-id: uint }
  {
    batch-id: uint,
    auditor: principal,
    audit-date: uint,
    compliance-score: uint,
    findings: (string-ascii 500),
    status: (string-ascii 20)
  }
)

(define-map authorized-manufacturers
  { manufacturer: principal }
  { authorized: bool, name: (string-ascii 100) }
)

(define-map authorized-auditors
  { auditor: principal }
  { authorized: bool, certification: (string-ascii 100) }
)

(define-map supply-chain-participants
  { participant: principal }
  { 
    authorized: bool,
    participant-type: (string-ascii 50),
    name: (string-ascii 100)
  }
)

(define-public (authorize-manufacturer (manufacturer principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-manufacturers
      { manufacturer: manufacturer }
      { authorized: true, name: name }
    ))
  )
)

(define-public (authorize-auditor (auditor principal) (certification (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-auditors
      { auditor: auditor }
      { authorized: true, certification: certification }
    ))
  )
)

(define-public (authorize-participant (participant principal) (participant-type (string-ascii 50)) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set supply-chain-participants
      { participant: participant }
      { 
        authorized: true,
        participant-type: participant-type,
        name: name
      }
    ))
  )
)

(define-public (create-batch 
  (product-name (string-ascii 100))
  (quantity uint)
  (manufacture-date uint)
  (expiry-date uint))
  (let
    (
      (batch-id (var-get next-batch-id))
      (manufacturer-info (map-get? authorized-manufacturers { manufacturer: tx-sender }))
    )
    (asserts! (is-some manufacturer-info) err-unauthorized)
    (asserts! (get authorized (unwrap-panic manufacturer-info)) err-unauthorized)
    
    (map-set batches
      { batch-id: batch-id }
      {
        product-name: product-name,
        manufacturer: tx-sender,
        quantity: quantity,
        manufacture-date: manufacture-date,
        expiry-date: expiry-date,
        status: "manufactured",
        current-holder: tx-sender,
        created-at: stacks-block-height
      }
    )
    
    (map-set batch-sequence-counter
      { batch-id: batch-id }
      { count: u0 }
    )
    
    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

(define-public (transfer-batch 
  (batch-id uint)
  (to-holder principal)
  (location (string-ascii 100))
  (temperature int)
  (notes (string-ascii 200)))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
      (sequence-info (map-get? batch-sequence-counter { batch-id: batch-id }))
      (participant-info (map-get? supply-chain-participants { participant: to-holder }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-some sequence-info) err-not-found)
    (asserts! (is-some participant-info) err-unauthorized)
    
    (let
      (
        (batch (unwrap-panic batch-info))
        (sequence-count (get count (unwrap-panic sequence-info)))
        (participant (unwrap-panic participant-info))
      )
      (asserts! (is-eq (get current-holder batch) tx-sender) err-unauthorized)
      (asserts! (get authorized participant) err-unauthorized)
      
      (map-set batch-history
        { batch-id: batch-id, sequence: sequence-count }
        {
          from-holder: tx-sender,
          to-holder: to-holder,
          timestamp: stacks-block-height,
          location: location,
          temperature: temperature,
          notes: notes
        }
      )
      
      (map-set batches
        { batch-id: batch-id }
        (merge batch { current-holder: to-holder })
      )
      
      (map-set batch-sequence-counter
        { batch-id: batch-id }
        { count: (+ sequence-count u1) }
      )
      
      (ok true)
    )
  )
)

(define-public (update-batch-status (batch-id uint) (new-status (string-ascii 20)))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    
    (let
      (
        (batch (unwrap-panic batch-info))
      )
      (asserts! (is-eq (get current-holder batch) tx-sender) err-unauthorized)
      
      (map-set batches
        { batch-id: batch-id }
        (merge batch { status: new-status })
      )
      
      (ok true)
    )
  )
)

(define-public (create-audit 
  (batch-id uint)
  (compliance-score uint)
  (findings (string-ascii 500)))
  (let
    (
      (audit-id (var-get next-audit-id))
      (batch-info (map-get? batches { batch-id: batch-id }))
      (auditor-info (map-get? authorized-auditors { auditor: tx-sender }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-some auditor-info) err-unauthorized)
    (asserts! (get authorized (unwrap-panic auditor-info)) err-unauthorized)
    (asserts! (<= compliance-score u100) err-invalid-status)
    
    (map-set audits
      { audit-id: audit-id }
      {
        batch-id: batch-id,
        auditor: tx-sender,
        audit-date: stacks-block-height,
        compliance-score: compliance-score,
        findings: findings,
        status: "completed"
      }
    )
    
    (var-set next-audit-id (+ audit-id u1))
    (ok audit-id)
  )
)

(define-read-only (get-batch (batch-id uint))
  (map-get? batches { batch-id: batch-id })
)

(define-read-only (get-batch-history (batch-id uint) (sequence uint))
  (map-get? batch-history { batch-id: batch-id, sequence: sequence })
)

(define-read-only (get-audit (audit-id uint))
  (map-get? audits { audit-id: audit-id })
)

(define-read-only (get-manufacturer-info (manufacturer principal))
  (map-get? authorized-manufacturers { manufacturer: manufacturer })
)

(define-read-only (get-auditor-info (auditor principal))
  (map-get? authorized-auditors { auditor: auditor })
)

(define-read-only (get-participant-info (participant principal))
  (map-get? supply-chain-participants { participant: participant })
)

(define-read-only (get-batch-sequence-count (batch-id uint))
  (map-get? batch-sequence-counter { batch-id: batch-id })
)

(define-read-only (get-next-batch-id)
  (var-get next-batch-id)
)

(define-read-only (get-next-audit-id)
  (var-get next-audit-id)
)

(define-read-only (is-authorized-manufacturer (manufacturer principal))
  (match (map-get? authorized-manufacturers { manufacturer: manufacturer })
    manufacturer-info (get authorized manufacturer-info)
    false
  )
)

(define-read-only (is-authorized-auditor (auditor principal))
  (match (map-get? authorized-auditors { auditor: auditor })
    auditor-info (get authorized auditor-info)
    false
  )
)

(define-read-only (is-authorized-participant (participant principal))
  (match (map-get? supply-chain-participants { participant: participant })
    participant-info (get authorized participant-info)
    false
  )
)


(define-map quality-alerts
  { alert-id: uint }
  {
    batch-id: uint,
    reporter: principal,
    severity: uint,
    alert-type: (string-ascii 50),
    description: (string-ascii 300),
    created-at: uint,
    status: (string-ascii 20)
  }
)

(define-map batch-recalls
  { batch-id: uint }
  {
    recalled: bool,
    recall-date: uint,
    recall-reason: (string-ascii 200),
    recalled-by: principal
  }
)

(define-map batch-alert-count
  { batch-id: uint }
  { count: uint }
)

(define-public (create-quality-alert 
  (batch-id uint)
  (severity uint)
  (alert-type (string-ascii 50))
  (description (string-ascii 300)))
  (let
    (
      (alert-id (var-get next-alert-id))
      (batch-info (map-get? batches { batch-id: batch-id }))
      (auditor-authorized (is-authorized-auditor tx-sender))
      (manufacturer-authorized (is-authorized-manufacturer tx-sender))
      (alert-count-info (map-get? batch-alert-count { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (or auditor-authorized manufacturer-authorized) err-unauthorized)
    (asserts! (and (>= severity u1) (<= severity u5)) err-invalid-severity)
    
    (map-set quality-alerts
      { alert-id: alert-id }
      {
        batch-id: batch-id,
        reporter: tx-sender,
        severity: severity,
        alert-type: alert-type,
        description: description,
        created-at: stacks-block-height,
        status: "active"
      }
    )
    
    (map-set batch-alert-count
      { batch-id: batch-id }
      { count: (+ (default-to u0 (get count alert-count-info)) u1) }
    )
    
    (var-set next-alert-id (+ alert-id u1))
    (ok alert-id)
  )
)

(define-public (initiate-recall (batch-id uint) (recall-reason (string-ascii 200)))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
      (existing-recall (map-get? batch-recalls { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (or (is-authorized-auditor tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (is-none existing-recall) err-already-exists)
    
    (map-set batch-recalls
      { batch-id: batch-id }
      {
        recalled: true,
        recall-date: stacks-block-height,
        recall-reason: recall-reason,
        recalled-by: tx-sender
      }
    )
    
    (ok true)
  )
)

(define-read-only (is-batch-recalled (batch-id uint))
  (match (map-get? batch-recalls { batch-id: batch-id })
    recall-info (get recalled recall-info)
    false
  )
)

(define-read-only (get-quality-alert (alert-id uint))
  (map-get? quality-alerts { alert-id: alert-id })
)

(define-read-only (get-batch-recall-info (batch-id uint))
  (map-get? batch-recalls { batch-id: batch-id })
)

(define-read-only (get-batch-alert-count (batch-id uint))
  (default-to u0 (get count (map-get? batch-alert-count { batch-id: batch-id })))
)


(define-map batch-expiry-config
  { batch-id: uint }
  { 
    warning-threshold-blocks: uint,
    expiry-alert-sent: bool,
    warning-alert-sent: bool
  }
)

(define-map expiry-alerts
  { alert-id: uint }
  {
    batch-id: uint,
    alert-type: (string-ascii 20),
    blocks-until-expiry: uint,
    created-at: uint
  }
)

(define-public (configure-expiry-monitoring (batch-id uint) (warning-blocks uint))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
      (existing-config (map-get? batch-expiry-config { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-none existing-config) err-expiry-config-exists)
    (asserts! (is-eq (get manufacturer (unwrap-panic batch-info)) tx-sender) err-unauthorized)
    
    (map-set batch-expiry-config
      { batch-id: batch-id }
      {
        warning-threshold-blocks: warning-blocks,
        expiry-alert-sent: false,
        warning-alert-sent: false
      }
    )
    (ok true)
  )
)

(define-public (check-and-alert-expiry (batch-id uint))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
      (config-info (map-get? batch-expiry-config { batch-id: batch-id }))
      (alert-id (var-get next-alert-id))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-some config-info) err-not-found)
    
    (let
      (
        (batch (unwrap-panic batch-info))
        (config (unwrap-panic config-info))
        (current-block stacks-block-height)
        (expiry-block (get expiry-date batch))
        (warning-threshold (get warning-threshold-blocks config))
      )
      (if (>= current-block expiry-block)
        (if (not (get expiry-alert-sent config))
          (begin
            (map-set expiry-alerts
              { alert-id: alert-id }
              {
                batch-id: batch-id,
                alert-type: "expired",
                blocks-until-expiry: u0,
                created-at: current-block
              }
            )
            (map-set batch-expiry-config
              { batch-id: batch-id }
              (merge config { expiry-alert-sent: true })
            )
            (var-set next-alert-id (+ alert-id u1))
            (ok "expired-alert-created")
          )
          (ok "expired-alert-exists")
        )
        (if (and (<= (- expiry-block current-block) warning-threshold) (not (get warning-alert-sent config)))
          (begin
            (map-set expiry-alerts
              { alert-id: alert-id }
              {
                batch-id: batch-id,
                alert-type: "warning",
                blocks-until-expiry: (- expiry-block current-block),
                created-at: current-block
              }
            )
            (map-set batch-expiry-config
              { batch-id: batch-id }
              (merge config { warning-alert-sent: true })
            )
            (var-set next-alert-id (+ alert-id u1))
            (ok "warning-alert-created")
          )
          (ok "no-alert-needed")
        )
      )
    )
  )
)

(define-read-only (get-batch-expiry-status (batch-id uint))
  (match (map-get? batches { batch-id: batch-id })
    batch-info 
      (let ((current-block stacks-block-height) (expiry-block (get expiry-date batch-info)))
        (if (>= current-block expiry-block)
          "expired"
          (if (<= (- expiry-block current-block) warning-threshold-default)
            "warning"
            "valid"
          )
        )
      )
    "not-found"
  )
)

(define-read-only (get-expiry-alert (alert-id uint))
  (map-get? expiry-alerts { alert-id: alert-id })
)

(define-read-only (get-batch-expiry-config (batch-id uint))
  (map-get? batch-expiry-config { batch-id: batch-id })
)

(define-map consolidated-lots
  { lot-id: uint }
  {
    consolidated-by: principal,
    product-name: (string-ascii 100),
    total-quantity: uint,
    consolidation-date: uint,
    status: (string-ascii 20)
  }
)

(define-map lot-batch-mapping
  { lot-id: uint, batch-sequence: uint }
  { 
    original-batch-id: uint,
    quantity-included: uint
  }
)

(define-map batch-consolidation-status
  { batch-id: uint }
  { 
    consolidated: bool,
    lot-id: uint,
    quantity-used: uint
  }
)

(define-data-var next-lot-id uint u1)

(define-public (consolidate-batches (batch-id-1 uint) (quantity-1 uint) (batch-id-2 uint) (quantity-2 uint))
  (let
    (
      (lot-id (var-get next-lot-id))
      (batch-1-info (map-get? batches { batch-id: batch-id-1 }))
      (batch-2-info (map-get? batches { batch-id: batch-id-2 }))
    )
    (asserts! (is-some batch-1-info) err-not-found)
    (asserts! (is-some batch-2-info) err-not-found)
    (asserts! (is-authorized-participant tx-sender) err-unauthorized)
    
    (let 
      (
        (batch-1 (unwrap-panic batch-1-info))
        (batch-2 (unwrap-panic batch-2-info))
      )
      (asserts! (is-eq (get current-holder batch-1) tx-sender) err-unauthorized)
      (asserts! (is-eq (get current-holder batch-2) tx-sender) err-unauthorized)
      (asserts! (>= (get quantity batch-1) quantity-1) err-invalid-batch)
      (asserts! (>= (get quantity batch-2) quantity-2) err-invalid-batch)
      (asserts! (is-eq (get product-name batch-1) (get product-name batch-2)) err-invalid-batch)
      
      (map-set consolidated-lots
        { lot-id: lot-id }
        {
          consolidated-by: tx-sender,
          product-name: (get product-name batch-1),
          total-quantity: (+ quantity-1 quantity-2),
          consolidation-date: stacks-block-height,
          status: "active"
        }
      )
      
      (map-set lot-batch-mapping
        { lot-id: lot-id, batch-sequence: u0 }
        { original-batch-id: batch-id-1, quantity-included: quantity-1 }
      )
      
      (map-set lot-batch-mapping
        { lot-id: lot-id, batch-sequence: u1 }
        { original-batch-id: batch-id-2, quantity-included: quantity-2 }
      )
      
      (map-set batch-consolidation-status
        { batch-id: batch-id-1 }
        { consolidated: true, lot-id: lot-id, quantity-used: quantity-1 }
      )
      
      (map-set batch-consolidation-status
        { batch-id: batch-id-2 }
        { consolidated: true, lot-id: lot-id, quantity-used: quantity-2 }
      )
      
      (var-set next-lot-id (+ lot-id u1))
      (ok lot-id)
    )
  )
)



(define-read-only (get-consolidated-lot (lot-id uint))
  (map-get? consolidated-lots { lot-id: lot-id })
)

(define-read-only (get-lot-batch-composition (lot-id uint) (sequence uint))
  (map-get? lot-batch-mapping { lot-id: lot-id, batch-sequence: sequence })
)

(define-read-only (get-batch-consolidation-info (batch-id uint))
  (map-get? batch-consolidation-status { batch-id: batch-id })
)


(define-data-var next-certification-id uint u1)

(define-map batch-certifications
  { certification-id: uint }
  {
    batch-id: uint,
    certification-type: (string-ascii 50),
    certifier: principal,
    issued-at: uint,
    valid-until: uint,
    status: (string-ascii 20),
    verification-details: (string-ascii 200)
  }
)

(define-map certification-types
  { cert-type: (string-ascii 50) }
  { 
    active: bool,
    description: (string-ascii 100),
    required-for-transfer: bool
  }
)

(define-map authorized-certifiers
  { certifier: principal }
  { 
    authorized: bool,
    organization: (string-ascii 100),
    certification-types: (list 5 (string-ascii 50))
  }
)

(define-map batch-certification-index
  { batch-id: uint, cert-type: (string-ascii 50) }
  { 
    certification-id: uint,
    is-active: bool
  }
)

(define-public (register-certification-type 
  (cert-type (string-ascii 50))
  (description (string-ascii 100))
  (required bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set certification-types
      { cert-type: cert-type }
      { active: true, description: description, required-for-transfer: required }
    ))
  )
)

(define-public (authorize-certifier 
  (certifier principal)
  (organization (string-ascii 100))
  (cert-types (list 5 (string-ascii 50))))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-certifiers
      { certifier: certifier }
      { authorized: true, organization: organization, certification-types: cert-types }
    ))
  )
)

(define-public (issue-certification
  (batch-id uint)
  (cert-type (string-ascii 50))
  (valid-blocks uint)
  (details (string-ascii 200)))
  (let
    (
      (cert-id (var-get next-certification-id))
      (batch-info (map-get? batches { batch-id: batch-id }))
      (certifier-info (map-get? authorized-certifiers { certifier: tx-sender }))
      (cert-type-info (map-get? certification-types { cert-type: cert-type }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-some certifier-info) err-unauthorized)
    (asserts! (is-some cert-type-info) err-invalid-status)
    (asserts! (get authorized (unwrap-panic certifier-info)) err-unauthorized)
    (asserts! (get active (unwrap-panic cert-type-info)) err-invalid-status)
    
    (map-set batch-certifications
      { certification-id: cert-id }
      {
        batch-id: batch-id,
        certification-type: cert-type,
        certifier: tx-sender,
        issued-at: stacks-block-height,
        valid-until: (+ stacks-block-height valid-blocks),
        status: "active",
        verification-details: details
      }
    )
    
    (map-set batch-certification-index
      { batch-id: batch-id, cert-type: cert-type }
      { certification-id: cert-id, is-active: true }
    )
    
    (var-set next-certification-id (+ cert-id u1))
    (ok cert-id)
  )
)

(define-public (revoke-certification (certification-id uint))
  (let
    (
      (cert-info (map-get? batch-certifications { certification-id: certification-id }))
    )
    (asserts! (is-some cert-info) err-not-found)
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-eq tx-sender (get certifier (unwrap-panic cert-info)))) 
              err-unauthorized)
    
    (let ((cert (unwrap-panic cert-info)))
      (map-set batch-certifications
        { certification-id: certification-id }
        (merge cert { status: "revoked" })
      )
      
      (map-set batch-certification-index
        { batch-id: (get batch-id cert), cert-type: (get certification-type cert) }
        { certification-id: certification-id, is-active: false }
      )
      (ok true)
    )
  )
)

(define-read-only (get-certification (certification-id uint))
  (map-get? batch-certifications { certification-id: certification-id })
)

(define-read-only (get-batch-certification-status (batch-id uint) (cert-type (string-ascii 50)))
  (map-get? batch-certification-index { batch-id: batch-id, cert-type: cert-type })
)

(define-read-only (is-batch-certified (batch-id uint) (cert-type (string-ascii 50)))
  (match (map-get? batch-certification-index { batch-id: batch-id, cert-type: cert-type })
    index-info (and (get is-active index-info)
                    (match (map-get? batch-certifications { certification-id: (get certification-id index-info) })
                      cert-info (and (is-eq (get status cert-info) "active")
                                     (< stacks-block-height (get valid-until cert-info)))
                      false
                    ))
    false
  )
)

(define-read-only (get-certifier-info (certifier principal))
  (map-get? authorized-certifiers { certifier: certifier })
)

(define-read-only (get-certification-type-info (cert-type (string-ascii 50)))
  (map-get? certification-types { cert-type: cert-type })
)


(define-map entity-performance-metrics
  { entity: principal }
  { 
    total-batches-handled: uint,
    total-audits-passed: uint,
    total-audits-failed: uint,
    total-quality-alerts: uint,
    total-recalls: uint,
    quality-score: uint,
    last-updated: uint
  }
)

(define-map batch-quality-scores
  { batch-id: uint }
  { 
    overall-score: uint,
    audit-score: uint,
    alert-penalty: uint,
    expiry-management-score: uint,
    calculated-at: uint
  }
)

(define-public (calculate-batch-quality-score (batch-id uint))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
      (alert-count (get-batch-alert-count batch-id))
      (recall-info (map-get? batch-recalls { batch-id: batch-id }))
      (expiry-config (map-get? batch-expiry-config { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (let
      (
        (alert-penalty (if (> alert-count u0) (* alert-count u10) u0))
        (recall-penalty (if (is-some recall-info) u50 u0))
        (expiry-bonus (if (is-some expiry-config) u20 u0))
        (base-score u100)
        (final-score (if (>= base-score (+ alert-penalty recall-penalty))
                        (+ (- base-score (+ alert-penalty recall-penalty)) expiry-bonus)
                        u0))
      )
      (map-set batch-quality-scores
        { batch-id: batch-id }
        { 
          overall-score: final-score,
          audit-score: u0,
          alert-penalty: (+ alert-penalty recall-penalty),
          expiry-management-score: expiry-bonus,
          calculated-at: stacks-block-height
        }
      )
      (ok final-score)
    )
  )
)

(define-public (update-entity-reputation (entity principal))
  (let
    (
      (current-metrics (default-to 
        { total-batches-handled: u0, total-audits-passed: u0, total-audits-failed: u0, 
          total-quality-alerts: u0, total-recalls: u0, quality-score: u100, last-updated: u0 }
        (map-get? entity-performance-metrics { entity: entity })))
    )
    (let
      (
        (total-audits (+ (get total-audits-passed current-metrics) (get total-audits-failed current-metrics)))
        (pass-rate (if (> total-audits u0) 
                      (/ (* (get total-audits-passed current-metrics) u100) total-audits) 
                      u100))
        (alert-penalty (* (get total-quality-alerts current-metrics) u2))
        (recall-penalty (* (get total-recalls current-metrics) u15))
        (reputation-score (if (>= pass-rate (+ alert-penalty recall-penalty))
                            (- pass-rate (+ alert-penalty recall-penalty))
                            u0))
      )
      (map-set entity-performance-metrics
        { entity: entity }
        (merge current-metrics { quality-score: reputation-score, last-updated: stacks-block-height })
      )
      (ok reputation-score)
    )
  )
)

(define-read-only (get-entity-reputation (entity principal))
  (map-get? entity-performance-metrics { entity: entity })
)

(define-read-only (get-batch-quality-score (batch-id uint))
  (map-get? batch-quality-scores { batch-id: batch-id })
)

(define-read-only (is-high-reputation-entity (entity principal))
  (match (map-get? entity-performance-metrics { entity: entity })
    metrics (>= (get quality-score metrics) u70)
    false
  )
)