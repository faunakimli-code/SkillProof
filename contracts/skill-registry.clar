;; SkillRegistry Contract - Skill Definition and Management System
;; This contract manages skill categories, definitions, requirements, and statistics

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_INVALID_SKILL (err u201))
(define-constant ERR_INVALID_CATEGORY (err u202))
(define-constant ERR_SKILL_ALREADY_EXISTS (err u203))
(define-constant ERR_CATEGORY_ALREADY_EXISTS (err u204))
(define-constant ERR_INVALID_DIFFICULTY (err u205))
(define-constant ERR_INVALID_DURATION (err u206))
(define-constant ERR_PREREQUISITE_NOT_MET (err u207))
(define-constant ERR_SKILL_NOT_ACTIVE (err u208))

;; Data Variables
(define-data-var next-skill-id uint u1)
(define-data-var next-category-id uint u1)
(define-data-var total-skills uint u0)
(define-data-var total-categories uint u0)
(define-data-var total-skill-completions uint u0)

;; Data Maps

;; Skill categories
(define-map skill-categories
  { category-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    created-block: uint,
    is-active: bool,
    skill-count: uint,
    completion-count: uint
  }
)

;; Skill definitions
(define-map skills
  { skill-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    category-id: uint,
    difficulty-level: uint, ;; 1-10 scale
    estimated-hours: uint,
    prerequisites: (list 5 uint), ;; List of required skill IDs
    assessment-criteria: (string-ascii 500),
    created-block: uint,
    is-active: bool,
    completion-count: uint,
    average-score: uint,
    creator: principal
  }
)

;; Skill completion statistics
(define-map skill-stats
  { skill-id: uint }
  {
    total-attempts: uint,
    total-completions: uint,
    average-completion-time: uint,
    success-rate: uint,
    difficulty-rating: uint,
    last-updated: uint
  }
)

;; Category completion tracking
(define-map category-stats
  { category-id: uint }
  {
    total-skills: uint,
    total-completions: uint,
    average-difficulty: uint,
    most-popular-skill: (optional uint),
    completion-trend: uint
  }
)

;; Skill prerequisites mapping
(define-map skill-prerequisites
  { skill-id: uint, prerequisite-id: uint }
  {
    is-required: bool,
    minimum-score: uint
  }
)

;; Public Functions

;; Create a new skill category
(define-public (create-category (name (string-ascii 50)) (description (string-ascii 200)))
  (let 
    (
      (category-id (var-get next-category-id))
    )
    ;; Only contract owner can create categories
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    ;; Create category record
    (map-set skill-categories
      { category-id: category-id }
      {
        name: name,
        description: description,
        created-block: stacks-block-height,
        is-active: true,
        skill-count: u0,
        completion-count: u0
      }
    )
    
    ;; Initialize category stats
    (map-set category-stats
      { category-id: category-id }
      {
        total-skills: u0,
        total-completions: u0,
        average-difficulty: u0,
        most-popular-skill: none,
        completion-trend: u0
      }
    )
    
    ;; Update counters
    (var-set next-category-id (+ category-id u1))
    (var-set total-categories (+ (var-get total-categories) u1))
    
    (ok category-id)
  )
)

;; Add a new skill to the registry
(define-public (add-skill 
  (name (string-ascii 100))
  (description (string-ascii 300))
  (category-id uint)
  (difficulty-level uint)
  (estimated-hours uint)
  (prerequisites (list 5 uint))
  (assessment-criteria (string-ascii 500))
)
  (let 
    (
      (skill-id (var-get next-skill-id))
      (category-data (unwrap! (map-get? skill-categories { category-id: category-id }) ERR_INVALID_CATEGORY))
    )
    ;; Validate inputs
    (asserts! (and (>= difficulty-level u1) (<= difficulty-level u10)) ERR_INVALID_DIFFICULTY)
    (asserts! (> estimated-hours u0) ERR_INVALID_DURATION)
    (asserts! (get is-active category-data) ERR_INVALID_CATEGORY)
    
    ;; Verify prerequisites exist
    (asserts! (verify-prerequisites-exist prerequisites) ERR_PREREQUISITE_NOT_MET)
    
    ;; Create skill record
    (map-set skills
      { skill-id: skill-id }
      {
        name: name,
        description: description,
        category-id: category-id,
        difficulty-level: difficulty-level,
        estimated-hours: estimated-hours,
        prerequisites: prerequisites,
        assessment-criteria: assessment-criteria,
        created-block: stacks-block-height,
        is-active: true,
        completion-count: u0,
        average-score: u0,
        creator: tx-sender
      }
    )
    
    ;; Initialize skill statistics
    (map-set skill-stats
      { skill-id: skill-id }
      {
        total-attempts: u0,
        total-completions: u0,
        average-completion-time: u0,
        success-rate: u0,
        difficulty-rating: difficulty-level,
        last-updated: stacks-block-height
      }
    )
    
    ;; Add prerequisite mappings
    (set-skill-prerequisites skill-id prerequisites)
    
    ;; Update category skill count
    (map-set skill-categories
      { category-id: category-id }
      (merge category-data {
        skill-count: (+ (get skill-count category-data) u1)
      })
    )
    
    ;; Update category stats
    (update-category-statistics category-id)
    
    ;; Update counters
    (var-set next-skill-id (+ skill-id u1))
    (var-set total-skills (+ (var-get total-skills) u1))
    
    (ok skill-id)
  )
)

;; Update skill requirements (admin function)
(define-public (update-skill-requirements 
  (skill-id uint)
  (difficulty-level uint)
  (estimated-hours uint)
  (assessment-criteria (string-ascii 500))
)
  (let 
    (
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR_INVALID_SKILL))
    )
    ;; Only contract owner or skill creator can update
    (asserts! (or 
      (is-eq tx-sender CONTRACT_OWNER)
      (is-eq tx-sender (get creator skill-data))
    ) ERR_NOT_AUTHORIZED)
    
    ;; Validate inputs
    (asserts! (and (>= difficulty-level u1) (<= difficulty-level u10)) ERR_INVALID_DIFFICULTY)
    (asserts! (> estimated-hours u0) ERR_INVALID_DURATION)
    
    ;; Update skill data
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data {
        difficulty-level: difficulty-level,
        estimated-hours: estimated-hours,
        assessment-criteria: assessment-criteria
      })
    )
    
    ;; Update skill stats
    (update-skill-difficulty-rating skill-id difficulty-level)
    
    (ok true)
  )
)

;; Record skill completion (called by SkillProof contract)
(define-public (record-skill-completion 
  (skill-id uint)
  (completion-time uint)
  (score uint)
  (success bool)
)
  (let 
    (
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR_INVALID_SKILL))
      (stats-data (unwrap! (map-get? skill-stats { skill-id: skill-id }) ERR_INVALID_SKILL))
    )
    ;; Update skill completion count
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data {
        completion-count: (+ (get completion-count skill-data) u1),
        average-score: (calculate-new-average 
          (get average-score skill-data)
          (get completion-count skill-data)
          score
        )
      })
    )
    
    ;; Update skill statistics
    (map-set skill-stats
      { skill-id: skill-id }
      (merge stats-data {
        total-attempts: (+ (get total-attempts stats-data) u1),
        total-completions: (if success 
          (+ (get total-completions stats-data) u1)
          (get total-completions stats-data)
        ),
        average-completion-time: (calculate-new-average
          (get average-completion-time stats-data)
          (get total-attempts stats-data)
          completion-time
        ),
        success-rate: (calculate-success-rate
          (get total-completions stats-data)
          (+ (get total-attempts stats-data) u1)
        ),
        last-updated: stacks-block-height
      })
    )
    
    ;; Update category statistics
    (update-category-completion-stats (get category-id skill-data))
    
    ;; Update global counter
    (var-set total-skill-completions (+ (var-get total-skill-completions) u1))
    
    (ok true)
  )
)

;; Toggle skill active status
(define-public (toggle-skill-status (skill-id uint))
  (let 
    (
      (skill-data (unwrap! (map-get? skills { skill-id: skill-id }) ERR_INVALID_SKILL))
    )
    ;; Only contract owner can toggle status
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    
    ;; Update skill status
    (map-set skills
      { skill-id: skill-id }
      (merge skill-data {
        is-active: (not (get is-active skill-data))
      })
    )
    
    (ok (not (get is-active skill-data)))
  )
)

;; Private Helper Functions

;; Verify that all prerequisites exist and are active
(define-private (verify-prerequisites-exist (prerequisites (list 5 uint)))
  (is-eq (len (filter is-valid-prerequisite prerequisites)) (len prerequisites))
)

;; Check if a prerequisite skill exists and is active
(define-private (is-valid-prerequisite (skill-id uint))
  (match (map-get? skills { skill-id: skill-id })
    skill-data (get is-active skill-data)
    false
  )
)

;; Set prerequisite mappings for a skill
(define-private (set-skill-prerequisites (skill-id uint) (prerequisites (list 5 uint)))
  (fold set-prerequisite-for-skill prerequisites skill-id)
)

;; Helper function for folding prerequisites
(define-private (set-prerequisite-for-skill (prerequisite-id uint) (skill-id uint))
  (begin
    (map-set skill-prerequisites
      { skill-id: skill-id, prerequisite-id: prerequisite-id }
      {
        is-required: true,
        minimum-score: u70 ;; Default minimum score
      }
    )
    skill-id
  )
)


;; Calculate new average score
(define-private (calculate-new-average (current-avg uint) (current-count uint) (new-value uint))
  (if (is-eq current-count u0)
    new-value
    (/ (+ (* current-avg current-count) new-value) (+ current-count u1))
  )
)

;; Calculate success rate percentage
(define-private (calculate-success-rate (completions uint) (attempts uint))
  (if (is-eq attempts u0)
    u0
    (/ (* completions u100) attempts)
  )
)

;; Update category statistics after skill addition
(define-private (update-category-statistics (category-id uint))
  (match (map-get? skill-categories { category-id: category-id })
    category-data 
    (match (map-get? category-stats { category-id: category-id })
      stats-data
      (begin
        (map-set category-stats
          { category-id: category-id }
          (merge stats-data {
            total-skills: (get skill-count category-data)
          })
        )
        true
      )
      false
    )
    false
  )
)

;; Update category completion statistics
(define-private (update-category-completion-stats (category-id uint))
  (match (map-get? skill-categories { category-id: category-id })
    category-data
    (match (map-get? category-stats { category-id: category-id })
      stats-data
      (begin
        (map-set skill-categories
          { category-id: category-id }
          (merge category-data {
            completion-count: (+ (get completion-count category-data) u1)
          })
        )
        (map-set category-stats
          { category-id: category-id }
          (merge stats-data {
            total-completions: (+ (get total-completions stats-data) u1)
          })
        )
        true
      )
      false
    )
    false
  )
)

;; Update skill difficulty rating
(define-private (update-skill-difficulty-rating (skill-id uint) (new-difficulty uint))
  (match (map-get? skill-stats { skill-id: skill-id })
    stats-data
    (begin
      (map-set skill-stats
        { skill-id: skill-id }
        (merge stats-data {
          difficulty-rating: new-difficulty
        })
      )
      true
    )
    false
  )
)

;; Read-only Functions

;; Get skill information
(define-read-only (get-skill-info (skill-id uint))
  (map-get? skills { skill-id: skill-id })
)

;; Get category information
(define-read-only (get-category-info (category-id uint))
  (map-get? skill-categories { category-id: category-id })
)

;; Get skill statistics
(define-read-only (get-skill-statistics (skill-id uint))
  (map-get? skill-stats { skill-id: skill-id })
)

;; Get category statistics
(define-read-only (get-category-statistics (category-id uint))
  (map-get? category-stats { category-id: category-id })
)

;; Check if skill has prerequisites
(define-read-only (get-skill-prerequisites (skill-id uint))
  (match (map-get? skills { skill-id: skill-id })
    skill-data (get prerequisites skill-data)
    (list)
  )
)

;; Get prerequisite requirements for a skill
(define-read-only (get-prerequisite-requirement (skill-id uint) (prerequisite-id uint))
  (map-get? skill-prerequisites { skill-id: skill-id, prerequisite-id: prerequisite-id })
)

;; List active skills in a category
(define-read-only (list-skills-by-category (category-id uint))
  (match (map-get? skill-categories { category-id: category-id })
    category-data (get skill-count category-data)
    u0
  )
)

;; Get registry statistics
(define-read-only (get-registry-stats)
  {
    total-skills: (var-get total-skills),
    total-categories: (var-get total-categories),
    total-completions: (var-get total-skill-completions),
    next-skill-id: (var-get next-skill-id),
    next-category-id: (var-get next-category-id)
  }
)

;; Verify if skill is active and available
(define-read-only (is-skill-available (skill-id uint))
  (match (map-get? skills { skill-id: skill-id })
    skill-data (get is-active skill-data)
    false
  )
)

;; Get skill difficulty level
(define-read-only (get-skill-difficulty (skill-id uint))
  (match (map-get? skills { skill-id: skill-id })
    skill-data (get difficulty-level skill-data)
    u0
  )
)

;; Get estimated hours for skill
(define-read-only (get-skill-duration (skill-id uint))
  (match (map-get? skills { skill-id: skill-id })
    skill-data (get estimated-hours skill-data)
    u0
  )
)

;; title: skill-registry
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

