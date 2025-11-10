;; title: hazmat-response-coordinator
;; version: 1.0.0
;; summary: Hazardous materials emergency response coordination system
;; description: Coordinates hazmat incident response, chemical hazard identification,
;;              specialized team deployment, and public safety management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-team-unavailable (err u105))
(define-constant err-invalid-severity (err u106))
(define-constant err-already-deployed (err u107))
(define-constant err-incident-closed (err u108))

;; Incident status constants
(define-constant status-reported u1)
(define-constant status-responding u2)
(define-constant status-contained u3)
(define-constant status-under-control u4)
(define-constant status-resolved u5)
(define-constant status-closed u6)

;; Severity levels
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-major u3)
(define-constant severity-critical u4)
(define-constant severity-catastrophic u5)

;; Hazard class constants
(define-constant hazard-flammable u1)
(define-constant hazard-toxic u2)
(define-constant hazard-corrosive u3)
(define-constant hazard-radioactive u4)
(define-constant hazard-explosive u5)
(define-constant hazard-oxidizer u6)
(define-constant hazard-compressed-gas u7)

;; Team specialization constants
(define-constant team-hazmat u1)
(define-constant team-chemical u2)
(define-constant team-fire u3)
(define-constant team-medical u4)
(define-constant team-technical-rescue u5)
(define-constant team-decontamination u6)

;; Containment status
(define-constant containment-planning u1)
(define-constant containment-in-progress u2)
(define-constant containment-established u3)
(define-constant containment-verified u4)

;; Data Variables
(define-data-var incident-id-nonce uint u0)
(define-data-var chemical-id-nonce uint u0)
(define-data-var team-id-nonce uint u0)
(define-data-var deployment-id-nonce uint u0)
(define-data-var containment-plan-id-nonce uint u0)
(define-data-var total-active-incidents uint u0)
(define-data-var total-resolved-incidents uint u0)

;; Data Maps

;; Incidents
(define-map incidents
  uint
  {
    reporter: principal,
    location: (string-ascii 200),
    chemical-id: uint,
    severity: uint,
    status: uint,
    description: (string-ascii 500),
    reported-at: uint,
    resolved-at: (optional uint),
    teams-deployed: uint,
    evacuation-ordered: bool
  }
)

;; Chemicals database
(define-map chemicals
  uint
  {
    name: (string-ascii 100),
    un-number: (string-ascii 10),
    cas-number: (string-ascii 20),
    hazard-class: uint,
    sds-reference: (string-ascii 100),
    emergency-contact: (string-ascii 50),
    registered-by: principal
  }
)

;; Response teams
(define-map response-teams
  uint
  {
    team-name: (string-ascii 100),
    specialization: uint,
    contact-info: (string-ascii 200),
    certification-expiry: uint,
    available: bool,
    total-deployments: uint,
    registered-by: principal
  }
)

;; Team deployments
(define-map deployments
  uint
  {
    incident-id: uint,
    team-id: uint,
    deployed-at: uint,
    estimated-arrival: uint,
    arrived-at: (optional uint),
    status: uint
  }
)

;; Incident deployments tracking
(define-map incident-deployments
  { incident-id: uint, deployment-index: uint }
  uint
)

;; Containment plans
(define-map containment-plans
  uint
  {
    incident-id: uint,
    strategy: (string-ascii 500),
    equipment-required: (string-ascii 300),
    evacuation-radius: uint,
    perimeter-established: bool,
    status: uint,
    created-by: principal,
    created-at: uint
  }
)

;; Public Functions

;; Report new hazmat incident
(define-public (report-incident
    (location (string-ascii 200))
    (chemical-id uint)
    (severity uint)
    (description (string-ascii 500)))
  (let
    (
      (new-incident-id (+ (var-get incident-id-nonce) u1))
    )
    (asserts! (is-some (map-get? chemicals chemical-id)) err-not-found)
    (asserts! (or (is-eq severity severity-minor)
                  (is-eq severity severity-moderate)
                  (is-eq severity severity-major)
                  (is-eq severity severity-critical)
                  (is-eq severity severity-catastrophic)) err-invalid-severity)
    
    (map-set incidents new-incident-id
      {
        reporter: tx-sender,
        location: location,
        chemical-id: chemical-id,
        severity: severity,
        status: status-reported,
        description: description,
        reported-at: block-height,
        resolved-at: none,
        teams-deployed: u0,
        evacuation-ordered: false
      }
    )
    (var-set incident-id-nonce new-incident-id)
    (var-set total-active-incidents (+ (var-get total-active-incidents) u1))
    (ok new-incident-id)
  )
)

;; Register chemical in database
(define-public (register-chemical
    (name (string-ascii 100))
    (un-number (string-ascii 10))
    (cas-number (string-ascii 20))
    (hazard-class uint)
    (sds-reference (string-ascii 100))
    (emergency-contact (string-ascii 50)))
  (let
    (
      (new-chemical-id (+ (var-get chemical-id-nonce) u1))
    )
    (asserts! (or (is-eq hazard-class hazard-flammable)
                  (is-eq hazard-class hazard-toxic)
                  (is-eq hazard-class hazard-corrosive)
                  (is-eq hazard-class hazard-radioactive)
                  (is-eq hazard-class hazard-explosive)
                  (is-eq hazard-class hazard-oxidizer)
                  (is-eq hazard-class hazard-compressed-gas)) err-invalid-status)
    
    (map-set chemicals new-chemical-id
      {
        name: name,
        un-number: un-number,
        cas-number: cas-number,
        hazard-class: hazard-class,
        sds-reference: sds-reference,
        emergency-contact: emergency-contact,
        registered-by: tx-sender
      }
    )
    (var-set chemical-id-nonce new-chemical-id)
    (ok new-chemical-id)
  )
)

;; Register response team
(define-public (register-response-team
    (team-name (string-ascii 100))
    (specialization uint)
    (contact-info (string-ascii 200))
    (certification-expiry uint))
  (let
    (
      (new-team-id (+ (var-get team-id-nonce) u1))
    )
    (asserts! (> certification-expiry block-height) err-invalid-status)
    (asserts! (or (is-eq specialization team-hazmat)
                  (is-eq specialization team-chemical)
                  (is-eq specialization team-fire)
                  (is-eq specialization team-medical)
                  (is-eq specialization team-technical-rescue)
                  (is-eq specialization team-decontamination)) err-invalid-status)
    
    (map-set response-teams new-team-id
      {
        team-name: team-name,
        specialization: specialization,
        contact-info: contact-info,
        certification-expiry: certification-expiry,
        available: true,
        total-deployments: u0,
        registered-by: tx-sender
      }
    )
    (var-set team-id-nonce new-team-id)
    (ok new-team-id)
  )
)

;; Deploy team to incident
(define-public (deploy-team
    (incident-id uint)
    (team-id uint)
    (estimated-arrival uint))
  (let
    (
      (incident-data (unwrap! (map-get? incidents incident-id) err-not-found))
      (team-data (unwrap! (map-get? response-teams team-id) err-not-found))
      (new-deployment-id (+ (var-get deployment-id-nonce) u1))
      (deployment-index (get teams-deployed incident-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get available team-data) err-team-unavailable)
    (asserts! (> (get certification-expiry team-data) block-height) err-invalid-status)
    (asserts! (or (is-eq (get status incident-data) status-reported)
                  (is-eq (get status incident-data) status-responding)
                  (is-eq (get status incident-data) status-contained)) err-incident-closed)
    
    (map-set deployments new-deployment-id
      {
        incident-id: incident-id,
        team-id: team-id,
        deployed-at: block-height,
        estimated-arrival: estimated-arrival,
        arrived-at: none,
        status: status-responding
      }
    )
    
    (map-set incident-deployments { incident-id: incident-id, deployment-index: deployment-index } new-deployment-id)
    
    (map-set incidents incident-id
      (merge incident-data
        {
          status: status-responding,
          teams-deployed: (+ deployment-index u1)
        }
      )
    )
    
    (map-set response-teams team-id
      (merge team-data
        {
          available: false,
          total-deployments: (+ (get total-deployments team-data) u1)
        }
      )
    )
    
    (var-set deployment-id-nonce new-deployment-id)
    (ok new-deployment-id)
  )
)

;; Mark team arrival at incident
(define-public (mark-team-arrived (deployment-id uint))
  (let
    (
      (deployment-data (unwrap! (map-get? deployments deployment-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (get arrived-at deployment-data)) err-already-deployed)
    
    (map-set deployments deployment-id
      (merge deployment-data { arrived-at: (some block-height) })
    )
    (ok true)
  )
)

;; Create containment plan
(define-public (create-containment-plan
    (incident-id uint)
    (strategy (string-ascii 500))
    (equipment-required (string-ascii 300))
    (evacuation-radius uint))
  (let
    (
      (incident-data (unwrap! (map-get? incidents incident-id) err-not-found))
      (new-plan-id (+ (var-get containment-plan-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq (get status incident-data) status-responding)
                  (is-eq (get status incident-data) status-contained)) err-invalid-status)
    
    (map-set containment-plans new-plan-id
      {
        incident-id: incident-id,
        strategy: strategy,
        equipment-required: equipment-required,
        evacuation-radius: evacuation-radius,
        perimeter-established: false,
        status: containment-planning,
        created-by: tx-sender,
        created-at: block-height
      }
    )
    (var-set containment-plan-id-nonce new-plan-id)
    (ok new-plan-id)
  )
)

;; Update containment status
(define-public (update-containment-status (plan-id uint) (new-status uint) (perimeter-established bool))
  (let
    (
      (plan-data (unwrap! (map-get? containment-plans plan-id) err-not-found))
      (incident-data (unwrap! (map-get? incidents (get incident-id plan-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq new-status containment-in-progress)
                  (is-eq new-status containment-established)
                  (is-eq new-status containment-verified)) err-invalid-status)
    
    (map-set containment-plans plan-id
      (merge plan-data
        {
          status: new-status,
          perimeter-established: perimeter-established
        }
      )
    )
    
    (if (is-eq new-status containment-established)
      (map-set incidents (get incident-id plan-data)
        (merge incident-data { status: status-contained })
      )
      true
    )
    (ok true)
  )
)

;; Issue evacuation order
(define-public (issue-evacuation-order (incident-id uint))
  (let
    (
      (incident-data (unwrap! (map-get? incidents incident-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq (get status incident-data) status-reported)
                  (is-eq (get status incident-data) status-responding)
                  (is-eq (get status incident-data) status-contained)) err-invalid-status)
    
    (map-set incidents incident-id
      (merge incident-data { evacuation-ordered: true })
    )
    (ok true)
  )
)

;; Update incident status
(define-public (update-incident-status (incident-id uint) (new-status uint))
  (let
    (
      (incident-data (unwrap! (map-get? incidents incident-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (or (is-eq new-status status-responding)
                  (is-eq new-status status-contained)
                  (is-eq new-status status-under-control)
                  (is-eq new-status status-resolved)
                  (is-eq new-status status-closed)) err-invalid-status)
    
    (if (is-eq new-status status-resolved)
      (begin
        (map-set incidents incident-id
          (merge incident-data
            {
              status: new-status,
              resolved-at: (some block-height)
            }
          )
        )
        (var-set total-active-incidents (- (var-get total-active-incidents) u1))
        (var-set total-resolved-incidents (+ (var-get total-resolved-incidents) u1))
        (ok true)
      )
      (begin
        (map-set incidents incident-id
          (merge incident-data { status: new-status })
        )
        (ok true)
      )
    )
  )
)

;; Release team from deployment
(define-public (release-team (team-id uint))
  (let
    (
      (team-data (unwrap! (map-get? response-teams team-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get available team-data)) err-invalid-status)
    
    (map-set response-teams team-id
      (merge team-data { available: true })
    )
    (ok true)
  )
)

;; Update team availability
(define-public (update-team-availability (team-id uint) (available bool))
  (let
    (
      (team-data (unwrap! (map-get? response-teams team-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq tx-sender (get registered-by team-data))) err-unauthorized)
    
    (map-set response-teams team-id
      (merge team-data { available: available })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get incident details
(define-read-only (get-incident (incident-id uint))
  (ok (map-get? incidents incident-id))
)

;; Get chemical details
(define-read-only (get-chemical (chemical-id uint))
  (ok (map-get? chemicals chemical-id))
)

;; Get response team details
(define-read-only (get-response-team (team-id uint))
  (ok (map-get? response-teams team-id))
)

;; Get deployment details
(define-read-only (get-deployment (deployment-id uint))
  (ok (map-get? deployments deployment-id))
)

;; Get incident deployment by index
(define-read-only (get-incident-deployment (incident-id uint) (deployment-index uint))
  (match (map-get? incident-deployments { incident-id: incident-id, deployment-index: deployment-index })
    deployment-id (ok (map-get? deployments deployment-id))
    (ok none)
  )
)

;; Get containment plan
(define-read-only (get-containment-plan (plan-id uint))
  (ok (map-get? containment-plans plan-id))
)

;; Check if incident is active
(define-read-only (is-incident-active (incident-id uint))
  (match (map-get? incidents incident-id)
    incident-data
      (ok (and (not (is-eq (get status incident-data) status-resolved))
               (not (is-eq (get status incident-data) status-closed))))
    (ok false)
  )
)

;; Check if team is available and certified
(define-read-only (is-team-available (team-id uint))
  (match (map-get? response-teams team-id)
    team-data
      (ok (and (get available team-data)
               (> (get certification-expiry team-data) block-height)))
    (ok false)
  )
)

;; Get total active incidents
(define-read-only (get-total-active-incidents)
  (ok (var-get total-active-incidents))
)

;; Get total resolved incidents
(define-read-only (get-total-resolved-incidents)
  (ok (var-get total-resolved-incidents))
)

;; Get incident nonce
(define-read-only (get-incident-nonce)
  (ok (var-get incident-id-nonce))
)

;; Get chemical nonce
(define-read-only (get-chemical-nonce)
  (ok (var-get chemical-id-nonce))
)

;; Get team nonce
(define-read-only (get-team-nonce)
  (ok (var-get team-id-nonce))
)

;; Get deployment nonce
(define-read-only (get-deployment-nonce)
  (ok (var-get deployment-id-nonce))
)

;; Get containment plan nonce
(define-read-only (get-containment-plan-nonce)
  (ok (var-get containment-plan-id-nonce))
)

