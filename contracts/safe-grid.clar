;; SafeGrid - Blockchain-AI Public Safety Grid Smart Contract
;; A decentralized public safety monitoring system using IoT sensors

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_SENSOR_NOT_FOUND (err u101))
(define-constant ERR_INCIDENT_NOT_FOUND (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_STATUS_TRANSITION (err u105))
(define-constant ERR_INSUFFICIENT_FUNDS (err u106))

;; Data Variables
(define-data-var next-sensor-id uint u1)
(define-data-var next-incident-id uint u1)
(define-data-var contract-paused bool false)
(define-data-var min-verification-count uint u3)
(define-data-var reward-pool uint u1000000) ;; 1M microSTX

;; Data Maps

;; Sensor registry: maps sensor ID to sensor details
(define-map sensors
  { sensor-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    latitude: int,
    longitude: int,
    sensor-type: (string-ascii 32),
    status: (string-ascii 16),
    created-at: uint,
    last-active: uint
  }
)

;; Incident database: maps incident ID to incident details
(define-map incidents
  { incident-id: uint }
  {
    sensor-id: uint,
    reporter: principal,
    description: (string-ascii 256),
    hazard-type: (string-ascii 32),
    severity: (string-ascii 16),
    latitude: int,
    longitude: int,
    status: (string-ascii 16),
    created-at: uint,
    verified-at: (optional uint),
    resolved-at: (optional uint),
    verification-count: uint,
    total-confidence: uint
  }
)

;; Incident verifications: tracks who verified what
(define-map incident-verifications
  { incident-id: uint, verifier: principal }
  {
    confidence-level: uint,
    verified-at: uint,
    notes: (optional (string-ascii 128))
  }
)

;; User statistics and reputation
(define-map user-stats
  { user: principal }
  {
    sensors-registered: uint,
    incidents-reported: uint,
    incidents-verified: uint,
    reputation-score: uint,
    total-rewards: uint
  }
)

;; Sensor type registry for validation
(define-map valid-sensor-types
  { type-name: (string-ascii 32) }
  { is-valid: bool }
)

;; Hazard type registry for validation
(define-map valid-hazard-types
  { type-name: (string-ascii 32) }
  { is-valid: bool }
)

;; Initialize valid sensor and hazard types
(map-set valid-sensor-types { type-name: "environmental" } { is-valid: true })
(map-set valid-sensor-types { type-name: "infrastructure" } { is-valid: true })
(map-set valid-sensor-types { type-name: "security" } { is-valid: true })
(map-set valid-sensor-types { type-name: "weather" } { is-valid: true })
(map-set valid-sensor-types { type-name: "traffic" } { is-valid: true })

(map-set valid-hazard-types { type-name: "environmental" } { is-valid: true })
(map-set valid-hazard-types { type-name: "infrastructure" } { is-valid: true })
(map-set valid-hazard-types { type-name: "security" } { is-valid: true })
(map-set valid-hazard-types { type-name: "weather" } { is-valid: true })
(map-set valid-hazard-types { type-name: "traffic" } { is-valid: true })

;; Helper Functions

;; Check if contract is paused
(define-private (is-contract-paused)
  (var-get contract-paused)
)

;; Check if user is contract owner
(define-private (is-contract-owner (user principal))
  (is-eq user CONTRACT_OWNER)
)

;; Validate sensor type
(define-private (is-valid-sensor-type (sensor-type (string-ascii 32)))
  (default-to false (get is-valid (map-get? valid-sensor-types { type-name: sensor-type })))
)

;; Validate hazard type
(define-private (is-valid-hazard-type (hazard-type (string-ascii 32)))
  (default-to false (get is-valid (map-get? valid-hazard-types { type-name: hazard-type })))
)

;; Validate severity level
(define-private (is-valid-severity (severity (string-ascii 16)))
  (or (is-eq severity "low")
      (is-eq severity "medium")
      (is-eq severity "high")
      (is-eq severity "critical"))
)

;; Calculate reward amount based on severity and verification count
(define-private (calculate-reward (severity (string-ascii 16)) (verification-count uint))
  (let (
    (base-reward (if (is-eq severity "low") u10
                    (if (is-eq severity "medium") u25
                       (if (is-eq severity "high") u50 u100))))
    (verification-bonus (* verification-count u5))
  )
    (+ base-reward verification-bonus)
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (action (string-ascii 16)) (reward uint))
  (let (
    (current-stats (default-to
      {
        sensors-registered: u0,
        incidents-reported: u0,
        incidents-verified: u0,
        reputation-score: u100,
        total-rewards: u0
      }
      (map-get? user-stats { user: user })
    ))
  )
    (if (is-eq action "sensor-reg")
      (map-set user-stats { user: user }
        (merge current-stats
          { sensors-registered: (+ (get sensors-registered current-stats) u1) }
        )
      )
      (if (is-eq action "incident-rep")
        (map-set user-stats { user: user }
          (merge current-stats
            {
              incidents-reported: (+ (get incidents-reported current-stats) u1),
              reputation-score: (+ (get reputation-score current-stats) u5),
              total-rewards: (+ (get total-rewards current-stats) reward)
            }
          )
        )
        (if (is-eq action "incident-ver")
          (map-set user-stats { user: user }
            (merge current-stats
              {
                incidents-verified: (+ (get incidents-verified current-stats) u1),
                reputation-score: (+ (get reputation-score current-stats) u2),
                total-rewards: (+ (get total-rewards current-stats) reward)
              }
            )
          )
          true
        )
      )
    )
  )
)

;; Public Functions

;; Register a new IoT sensor
(define-public (register-sensor (name (string-ascii 64)) (latitude int) (longitude int) (sensor-type (string-ascii 32)))
  (let (
    (sensor-id (var-get next-sensor-id))
    (current-time stacks-block-height)
  )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-sensor-type sensor-type) ERR_INVALID_PARAMS)
    (asserts! (and (>= latitude -9000000) (<= latitude 9000000)) ERR_INVALID_PARAMS)
    (asserts! (and (>= longitude -18000000) (<= longitude 18000000)) ERR_INVALID_PARAMS)
    (asserts! (> (len name) u0) ERR_INVALID_PARAMS)
    
    (map-set sensors { sensor-id: sensor-id }
      {
        owner: tx-sender,
        name: name,
        latitude: latitude,
        longitude: longitude,
        sensor-type: sensor-type,
        status: "active",
        created-at: current-time,
        last-active: current-time
      }
    )
    
    (var-set next-sensor-id (+ sensor-id u1))
    (update-user-stats tx-sender "sensor-reg" u0)
    (ok sensor-id)
  )
)

;; Report a hazard incident
(define-public (report-incident 
    (sensor-id uint) 
    (description (string-ascii 256)) 
    (hazard-type (string-ascii 32)) 
    (severity (string-ascii 16))
  )
  (let (
    (incident-id (var-get next-incident-id))
    (current-time stacks-block-height)
    (sensor-data (unwrap! (map-get? sensors { sensor-id: sensor-id }) ERR_SENSOR_NOT_FOUND))
    (reward-amount (calculate-reward severity u0))
  )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-hazard-type hazard-type) ERR_INVALID_PARAMS)
    (asserts! (is-valid-severity severity) ERR_INVALID_PARAMS)
    (asserts! (> (len description) u0) ERR_INVALID_PARAMS)
    
    (map-set incidents { incident-id: incident-id }
      {
        sensor-id: sensor-id,
        reporter: tx-sender,
        description: description,
        hazard-type: hazard-type,
        severity: severity,
        latitude: (get latitude sensor-data),
        longitude: (get longitude sensor-data),
        status: "pending",
        created-at: current-time,
        verified-at: none,
        resolved-at: none,
        verification-count: u0,
        total-confidence: u0
      }
    )
    
    ;; Update sensor last active time
    (map-set sensors { sensor-id: sensor-id }
      (merge sensor-data { last-active: current-time })
    )
    
    (var-set next-incident-id (+ incident-id u1))
    (update-user-stats tx-sender "incident-rep" reward-amount)
    (ok incident-id)
  )
)

;; Verify an incident (community verification)
(define-public (verify-incident (incident-id uint) (confidence-level uint))
  (let (
    (current-time stacks-block-height)
    (incident-data (unwrap! (map-get? incidents { incident-id: incident-id }) ERR_INCIDENT_NOT_FOUND))
    (existing-verification (map-get? incident-verifications { incident-id: incident-id, verifier: tx-sender }))
    (reward-amount u10)
  )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (and (>= confidence-level u0) (<= confidence-level u100)) ERR_INVALID_PARAMS)
    (asserts! (is-eq (get status incident-data) "pending") ERR_INVALID_STATUS_TRANSITION)
    (asserts! (not (is-eq tx-sender (get reporter incident-data))) ERR_UNAUTHORIZED)
    (asserts! (is-none existing-verification) ERR_ALREADY_EXISTS)
    
    ;; Record the verification
    (map-set incident-verifications { incident-id: incident-id, verifier: tx-sender }
      {
        confidence-level: confidence-level,
        verified-at: current-time,
        notes: none
      }
    )
    
    ;; Update incident verification stats
    (let (
      (new-verification-count (+ (get verification-count incident-data) u1))
      (new-total-confidence (+ (get total-confidence incident-data) confidence-level))
      (should-verify (>= new-verification-count (var-get min-verification-count)))
    )
      (map-set incidents { incident-id: incident-id }
        (merge incident-data
          {
            verification-count: new-verification-count,
            total-confidence: new-total-confidence,
            status: (if should-verify "verified" "pending"),
            verified-at: (if should-verify (some current-time) none)
          }
        )
      )
      
      (update-user-stats tx-sender "incident-ver" reward-amount)
      (ok new-verification-count)
    )
  )
)

;; Resolve an incident (mark as resolved)
(define-public (resolve-incident (incident-id uint))
  (let (
    (current-time stacks-block-height)
    (incident-data (unwrap! (map-get? incidents { incident-id: incident-id }) ERR_INCIDENT_NOT_FOUND))
  )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender (get reporter incident-data)) 
                  (is-contract-owner tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status incident-data) "verified") ERR_INVALID_STATUS_TRANSITION)
    
    (map-set incidents { incident-id: incident-id }
      (merge incident-data
        {
          status: "resolved",
          resolved-at: (some current-time)
        }
      )
    )
    
    (ok true)
  )
)

;; Update sensor status
(define-public (update-sensor-status (sensor-id uint) (new-status (string-ascii 16)))
  (let (
    (sensor-data (unwrap! (map-get? sensors { sensor-id: sensor-id }) ERR_SENSOR_NOT_FOUND))
  )
    (asserts! (not (is-contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender (get owner sensor-data))
                  (is-contract-owner tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq new-status "active")
                  (is-eq new-status "inactive")
                  (is-eq new-status "maintenance")) ERR_INVALID_PARAMS)
    
    (map-set sensors { sensor-id: sensor-id }
      (merge sensor-data { status: new-status })
    )
    
    (ok true)
  )
)

;; Admin function: pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR_UNAUTHORIZED)
    (var-set contract-paused paused)
    (ok paused)
  )
)

;; Admin function: update minimum verification count
(define-public (set-min-verification-count (count uint))
  (begin
    (asserts! (is-contract-owner tx-sender) ERR_UNAUTHORIZED)
    (asserts! (and (>= count u1) (<= count u10)) ERR_INVALID_PARAMS)
    (var-set min-verification-count count)
    (ok count)
  )
)

;; Read-only Functions

;; Get sensor details
(define-read-only (get-sensor (sensor-id uint))
  (map-get? sensors { sensor-id: sensor-id })
)

;; Get incident details
(define-read-only (get-incident (incident-id uint))
  (map-get? incidents { incident-id: incident-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get verification details for an incident and verifier
(define-read-only (get-verification (incident-id uint) (verifier principal))
  (map-get? incident-verifications { incident-id: incident-id, verifier: verifier })
)

;; Get current sensor and incident counts
(define-read-only (get-system-stats)
  {
    total-sensors: (- (var-get next-sensor-id) u1),
    total-incidents: (- (var-get next-incident-id) u1),
    contract-paused: (var-get contract-paused),
    min-verification-count: (var-get min-verification-count),
    reward-pool: (var-get reward-pool)
  }
)

;; Check if sensor type is valid
(define-read-only (is-sensor-type-valid (sensor-type (string-ascii 32)))
  (is-valid-sensor-type sensor-type)
)

;; Check if hazard type is valid
(define-read-only (is-hazard-type-valid (hazard-type (string-ascii 32)))
  (is-valid-hazard-type hazard-type)
)

;; title: safe-grid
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

