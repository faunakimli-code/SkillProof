;; SkillProof Contract - Blockchain Apprenticeship Verification System
;; This contract manages apprentice registration, mentor verification, and skill certification

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_APPRENTICE (err u101))
(define-constant ERR_INVALID_MENTOR (err u102))
(define-constant ERR_ALREADY_REGISTERED (err u103))
(define-constant ERR_CERTIFICATION_NOT_FOUND (err u104))
(define-constant ERR_INVALID_SKILL (err u105))
(define-constant ERR_INSUFFICIENT_PROGRESS (err u106))
(define-constant ERR_INVALID_SCORE (err u107))
(define-constant ERR_MENTOR_NOT_QUALIFIED (err u108))

;; Data Variables
(define-data-var next-apprentice-id uint u1)
(define-data-var next-mentor-id uint u1)
(define-data-var next-certification-id uint u1)
(define-data-var total-certifications uint u0)
(define-data-var total-apprentices uint u0)
(define-data-var total-mentors uint u0)

;; Data Maps

;; Apprentice profiles
(define-map apprentices
  { apprentice-id: uint }
  {
    principal: principal,
    name: (string-ascii 50),
    email: (string-ascii 100),
    registration-block: uint,
    status: (string-ascii 20),
    skill-level: uint,
    completed-hours: uint,
    mentor-id: (optional uint),
    active-skills: (list 10 uint)
  }
)

;; Mentor profiles
(define-map mentors
  { mentor-id: uint }
  {
    principal: principal,
    name: (string-ascii 50),
    email: (string-ascii 100),
    verification-status: bool,
    expertise-areas: (list 5 uint),
    reputation-score: uint,
    active-apprentices: uint,
    total-certifications-issued: uint,
    registration-block: uint
  }
)

;; Certifications issued
(define-map certifications
  { certification-id: uint }
  {
    apprentice-id: uint,
    mentor-id: uint,
    skill-id: uint,
    issue-block: uint,
    completion-score: uint,
    verification-status: (string-ascii 20),
    completion-hours: uint,
    notes: (string-ascii 200)
  }
)

;; Progress tracking for apprentices
(define-map apprentice-progress
  { apprentice-id: uint, skill-id: uint }
  {
    start-block: uint,
    current-progress: uint,
    milestones-completed: uint,
    total-hours: uint,
    last-updated: uint,
    status: (string-ascii 20)
  }
)

;; Mentor-apprentice relationships
(define-map mentor-apprentice-map
  { mentor-id: uint, apprentice-id: uint }
  {
    start-block: uint,
    end-block: (optional uint),
    status: (string-ascii 20),
    satisfaction-rating: (optional uint)
  }
)

;; Principal to ID mappings
(define-map apprentice-principals principal uint)
(define-map mentor-principals principal uint)

;; Public Functions

;; Register a new apprentice
(define-public (register-apprentice (name (string-ascii 50)) (email (string-ascii 100)))
  (let 
    (
      (apprentice-id (var-get next-apprentice-id))
      (sender tx-sender)
    )
    ;; Check if already registered
    (asserts! (is-none (map-get? apprentice-principals sender)) ERR_ALREADY_REGISTERED)
    
    ;; Create apprentice record
    (map-set apprentices
      { apprentice-id: apprentice-id }
      {
        principal: sender,
        name: name,
        email: email,
        registration-block: stacks-block-height,
        status: "active",
        skill-level: u1,
        completed-hours: u0,
        mentor-id: none,
        active-skills: (list)
      }
    )
    
    ;; Map principal to ID
    (map-set apprentice-principals sender apprentice-id)
    
    ;; Update counters
    (var-set next-apprentice-id (+ apprentice-id u1))
    (var-set total-apprentices (+ (var-get total-apprentices) u1))
    
    (ok apprentice-id)
  )
)

;; Register a new mentor
(define-public (register-mentor 
  (name (string-ascii 50)) 
  (email (string-ascii 100)) 
  (expertise-areas (list 5 uint))
)
  (let 
    (
      (mentor-id (var-get next-mentor-id))
      (sender tx-sender)
    )
    ;; Check if already registered
    (asserts! (is-none (map-get? mentor-principals sender)) ERR_ALREADY_REGISTERED)
    
    ;; Create mentor record
    (map-set mentors
      { mentor-id: mentor-id }
      {
        principal: sender,
        name: name,
        email: email,
        verification-status: false, ;; Requires admin verification
        expertise-areas: expertise-areas,
        reputation-score: u100, ;; Starting score
        active-apprentices: u0,
        total-certifications-issued: u0,
        registration-block: stacks-block-height
      }
    )
    
    ;; Map principal to ID
    (map-set mentor-principals sender mentor-id)
    
    ;; Update counters
    (var-set next-mentor-id (+ mentor-id u1))
    (var-set total-mentors (+ (var-get total-mentors) u1))
    
    (ok mentor-id)
  )
)

;; Assign mentor to apprentice
(define-public (assign-mentor (apprentice-id uint) (mentor-id uint))
  (let 
    (
      (apprentice-data (unwrap! (map-get? apprentices { apprentice-id: apprentice-id }) ERR_INVALID_APPRENTICE))
      (mentor-data (unwrap! (map-get? mentors { mentor-id: mentor-id }) ERR_INVALID_MENTOR))
    )
    ;; Check mentor verification status
    (asserts! (get verification-status mentor-data) ERR_MENTOR_NOT_QUALIFIED)
    
    ;; Update apprentice with mentor assignment
    (map-set apprentices
      { apprentice-id: apprentice-id }
      (merge apprentice-data { mentor-id: (some mentor-id) })
    )
    
    ;; Create mentor-apprentice relationship
    (map-set mentor-apprentice-map
      { mentor-id: mentor-id, apprentice-id: apprentice-id }
      {
        start-block: stacks-block-height,
        end-block: none,
        status: "active",
        satisfaction-rating: none
      }
    )
    
    ;; Update mentor's active apprentice count
    (map-set mentors
      { mentor-id: mentor-id }
      (merge mentor-data { active-apprentices: (+ (get active-apprentices mentor-data) u1) })
    )
    
    (ok true)
  )
)

;; Start skill training for apprentice
(define-public (start-skill-training (apprentice-id uint) (skill-id uint))
  (let 
    (
      (apprentice-data (unwrap! (map-get? apprentices { apprentice-id: apprentice-id }) ERR_INVALID_APPRENTICE))
      (sender tx-sender)
    )
    ;; Verify sender is the apprentice or their mentor
    (asserts! (or 
      (is-eq sender (get principal apprentice-data))
      (and 
        (is-some (get mentor-id apprentice-data))
        (is-some (map-get? mentor-principals sender))
      )
    ) ERR_NOT_AUTHORIZED)
    
    ;; Create progress tracking record
    (map-set apprentice-progress
      { apprentice-id: apprentice-id, skill-id: skill-id }
      {
        start-block: stacks-block-height,
        current-progress: u0,
        milestones-completed: u0,
        total-hours: u0,
        last-updated: stacks-block-height,
        status: "in-progress"
      }
    )
    
    (ok true)
  )
)

;; Update apprentice progress
(define-public (update-progress 
  (apprentice-id uint) 
  (skill-id uint) 
  (progress-increment uint)
  (hours-increment uint)
)
  (let 
    (
      (progress-data (unwrap! (map-get? apprentice-progress { apprentice-id: apprentice-id, skill-id: skill-id }) ERR_INVALID_SKILL))
      (apprentice-data (unwrap! (map-get? apprentices { apprentice-id: apprentice-id }) ERR_INVALID_APPRENTICE))
      (sender tx-sender)
      (new-progress (+ (get current-progress progress-data) progress-increment))
      (new-hours (+ (get total-hours progress-data) hours-increment))
    )
    ;; Verify sender is mentor of this apprentice
    (asserts! (and 
      (is-some (get mentor-id apprentice-data))
      (is-some (map-get? mentor-principals sender))
    ) ERR_NOT_AUTHORIZED)
    
    ;; Update progress
    (map-set apprentice-progress
      { apprentice-id: apprentice-id, skill-id: skill-id }
      (merge progress-data {
        current-progress: new-progress,
        total-hours: new-hours,
        last-updated: stacks-block-height,
        milestones-completed: (if (>= new-progress u100) 
          (+ (get milestones-completed progress-data) u1) 
          (get milestones-completed progress-data)
        )
      })
    )
    
    ;; Update apprentice total hours
    (map-set apprentices
      { apprentice-id: apprentice-id }
      (merge apprentice-data {
        completed-hours: (+ (get completed-hours apprentice-data) hours-increment)
      })
    )
    
    (ok new-progress)
  )
)

;; Issue certification
(define-public (issue-certification 
  (apprentice-id uint) 
  (skill-id uint) 
  (completion-score uint)
  (completion-hours uint)
  (notes (string-ascii 200))
)
  (let 
    (
      (certification-id (var-get next-certification-id))
      (mentor-id-opt (map-get? mentor-principals tx-sender))
      (mentor-id (unwrap! mentor-id-opt ERR_NOT_AUTHORIZED))
      (mentor-data (unwrap! (map-get? mentors { mentor-id: mentor-id }) ERR_INVALID_MENTOR))
      (apprentice-data (unwrap! (map-get? apprentices { apprentice-id: apprentice-id }) ERR_INVALID_APPRENTICE))
      (progress-data (unwrap! (map-get? apprentice-progress { apprentice-id: apprentice-id, skill-id: skill-id }) ERR_INVALID_SKILL))
    )
    ;; Verify mentor is verified and authorized
    (asserts! (get verification-status mentor-data) ERR_MENTOR_NOT_QUALIFIED)
    (asserts! (>= completion-score u60) ERR_INVALID_SCORE) ;; Minimum passing score
    (asserts! (>= (get current-progress progress-data) u100) ERR_INSUFFICIENT_PROGRESS)
    
    ;; Create certification record
    (map-set certifications
      { certification-id: certification-id }
      {
        apprentice-id: apprentice-id,
        mentor-id: mentor-id,
        skill-id: skill-id,
        issue-block: stacks-block-height,
        completion-score: completion-score,
        verification-status: "verified",
        completion-hours: completion-hours,
        notes: notes
      }
    )
    
    ;; Update progress status to completed
    (map-set apprentice-progress
      { apprentice-id: apprentice-id, skill-id: skill-id }
      (merge progress-data { status: "completed" })
    )
    
    ;; Update mentor stats
    (map-set mentors
      { mentor-id: mentor-id }
      (merge mentor-data {
        total-certifications-issued: (+ (get total-certifications-issued mentor-data) u1)
      })
    )
    
    ;; Update counters
    (var-set next-certification-id (+ certification-id u1))
    (var-set total-certifications (+ (var-get total-certifications) u1))
    
    (ok certification-id)
  )
)

;; Administrative function to verify mentor
(define-public (verify-mentor (mentor-id uint))
  (let 
    (
      (mentor-data (unwrap! (map-get? mentors { mentor-id: mentor-id }) ERR_INVALID_MENTOR))
    )
    ;; Only contract owner can verify mentors
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    ;; Update mentor verification status
    (map-set mentors
      { mentor-id: mentor-id }
      (merge mentor-data { verification-status: true })
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get apprentice profile
(define-read-only (get-apprentice-profile (apprentice-id uint))
  (map-get? apprentices { apprentice-id: apprentice-id })
)

;; Get mentor profile  
(define-read-only (get-mentor-profile (mentor-id uint))
  (map-get? mentors { mentor-id: mentor-id })
)

;; Get certification details
(define-read-only (get-certification (certification-id uint))
  (map-get? certifications { certification-id: certification-id })
)

;; Get apprentice progress for specific skill
(define-read-only (get-apprentice-progress (apprentice-id uint) (skill-id uint))
  (map-get? apprentice-progress { apprentice-id: apprentice-id, skill-id: skill-id })
)

;; Get apprentice ID by principal
(define-read-only (get-apprentice-id-by-principal (principal-addr principal))
  (map-get? apprentice-principals principal-addr)
)

;; Get mentor ID by principal
(define-read-only (get-mentor-id-by-principal (principal-addr principal))
  (map-get? mentor-principals principal-addr)
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-apprentices: (var-get total-apprentices),
    total-mentors: (var-get total-mentors),
    total-certifications: (var-get total-certifications),
    next-apprentice-id: (var-get next-apprentice-id),
    next-mentor-id: (var-get next-mentor-id),
    next-certification-id: (var-get next-certification-id)
  }
)

;; Verify if certification is valid
(define-read-only (verify-certification-valid (certification-id uint))
  (match (map-get? certifications { certification-id: certification-id })
    cert-data (is-eq (get verification-status cert-data) "verified")
    false
  )
)

;; Get mentor-apprentice relationship
(define-read-only (get-mentor-apprentice-relationship (mentor-id uint) (apprentice-id uint))
  (map-get? mentor-apprentice-map { mentor-id: mentor-id, apprentice-id: apprentice-id })
)

;; title: skill-proof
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

