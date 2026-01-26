import { Controller } from "@hotwired/stimulus"

const STACK_POSITIONS = {
  top:    { scale: 1,    offset: 0,  opacity: 1,   blur: 0, zIndex: 30 },
  second: { scale: 0.95, offset: 8,  opacity: 0.7, blur: 2, zIndex: 20 },
  third:  { scale: 0.9,  offset: 16, opacity: 0.4, blur: 4, zIndex: 10 }
}

const TRANSITION = "transform 0.15s ease, opacity 0.15s ease, filter 0.15s ease"
const SWIPE_THRESHOLD = 100
const PREFETCH_THRESHOLD = 10
const STORAGE_KEY = "dismissedRecipes"
const DISMISSAL_DURATION_MS = 24 * 60 * 60 * 1000

export default class extends Controller {
  static targets = ["card", "stack", "emptyState"]
  static values = { loadUrl: String, batchSize: { type: Number, default: 50 } }

  connect() {
    this.initializeState()
    this.cleanExpiredDismissals()
    this.hideDismissedCards()
    this.restorePosition()
    this.updateCards()
  }

  initializeState() {
    this.startX = 0
    this.currentX = 0
    this.isDragging = false
    this.isLoading = false
    this.loadedCount = this.visibleCardTargets.length
    this.hasMore = this.cardTargets.length >= this.batchSizeValue
  }

  get dismissedRecipes() {
    try {
      return JSON.parse(localStorage.getItem(STORAGE_KEY)) || {}
    } catch {
      return {}
    }
  }

  set dismissedRecipes(value) {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(value))
  }

  dismissRecipe(recipeId) {
    const dismissed = this.dismissedRecipes
    dismissed[recipeId] = Date.now()
    this.dismissedRecipes = dismissed
  }

  isRecipeDismissed(recipeId) {
    const dismissed = this.dismissedRecipes
    const dismissedAt = dismissed[recipeId]
    if (!dismissedAt) return false

    const isExpired = Date.now() - dismissedAt > DISMISSAL_DURATION_MS
    return !isExpired
  }

  cleanExpiredDismissals() {
    const dismissed = this.dismissedRecipes
    const now = Date.now()
    const cleaned = {}

    for (const [id, timestamp] of Object.entries(dismissed)) {
      if (now - timestamp <= DISMISSAL_DURATION_MS) {
        cleaned[id] = timestamp
      }
    }

    this.dismissedRecipes = cleaned
  }

  clearAllDismissals() {
    localStorage.removeItem(STORAGE_KEY)
  }

  get dismissedRecipeIds() {
    return Object.keys(this.dismissedRecipes)
  }

  hideDismissedCards() {
    this.cardTargets.forEach(card => {
      const recipeId = card.dataset.recipeId
      if (this.isRecipeDismissed(recipeId)) {
        card.dataset.dismissed = "true"
        card.style.display = "none"
      }
    })
  }

  get visibleCardTargets() {
    return this.cardTargets.filter(card => card.dataset.dismissed !== "true")
  }

  restorePosition() {
    this.currentIndex = 0
  }

  updateCards() {
    this.prefetchIfNeeded()

    if (this.isStackExhausted) {
      this.showEmptyState()
      return
    }

    const visibleCards = this.visibleCardTargets
    visibleCards.forEach((card, index) => this.positionCard(card, index, visibleCards))
  }

  get isStackExhausted() {
    const visibleCards = this.visibleCardTargets
    const isEmpty = visibleCards.length === 0
    const isComplete = this.currentIndex >= visibleCards.length
    return (isEmpty || isComplete) && !this.isLoading
  }

  positionCard(card, index, visibleCards) {
    const depth = index - this.currentIndex
    depth < 0 ? this.hideCard(card) : this.showCardAtDepth(card, depth)
  }

  hideCard(card) {
    Object.assign(card.style, {
      display: "none", transform: "", opacity: "", filter: ""
    })
  }

  showCardAtDepth(card, depth) {
    const position = this.positionForDepth(depth)
    if (!position) return this.hideCard(card)

    Object.assign(card.style, {
      display: "block",
      zIndex: position.zIndex,
      transform: `scale(${position.scale}) translateY(${position.offset}px)`,
      opacity: position.opacity,
      filter: position.blur ? `blur(${position.blur}px)` : "none"
    })
  }

  positionForDepth(depth) {
    const positions = [STACK_POSITIONS.top, STACK_POSITIONS.second, STACK_POSITIONS.third]
    return positions[depth]
  }

  showEmptyState() {
    this.stackTarget.classList.add("hidden")
    this.emptyStateTarget.classList.remove("hidden")
  }

  prefetchIfNeeded() {
    const shouldPrefetch = this.remainingCount <= PREFETCH_THRESHOLD
    if (shouldPrefetch && this.hasMore && !this.isLoading) this.loadMore()
  }

  async loadMore() {
    if (!this.loadUrlValue || this.isLoading || !this.hasMore) return
    this.isLoading = true

    try {
      const html = await this.fetchNextBatch()
      html ? this.appendCards(html) : this.markExhausted()
    } catch (error) {
      console.error("Failed to load more recipes:", error)
    } finally {
      this.isLoading = false
    }
  }

  async fetchNextBatch() {
    const url = new URL(this.loadUrlValue, window.location.origin)
    url.searchParams.set("offset", this.loadedCount.toString())

    const excludedIds = this.dismissedRecipeIds
    if (excludedIds.length > 0) {
      url.searchParams.set("excluded_ids", excludedIds.join(","))
    }

    const response = await fetch(url, {
      headers: { "Accept": "text/html", "X-Requested-With": "XMLHttpRequest" }
    })

    if (!response.ok) return null
    const html = await response.text()
    return html.trim() || null
  }

  appendCards(html) {
    this.stackTarget.insertAdjacentHTML("beforeend", html)
    this.hideDismissedCards()
    const added = this.visibleCardTargets.length - this.loadedCount

    if (added < this.batchSizeValue) this.markExhausted()
    this.loadedCount = this.visibleCardTargets.length
    this.updateCards()
  }

  markExhausted() {
    this.hasMore = false
  }

  dragStart(event) {
    if (this.isInteractiveElement(event.target)) return
    const visibleCards = this.visibleCardTargets
    if (this.currentIndex >= visibleCards.length) return

    this.beginDrag(event, visibleCards)
  }

  isInteractiveElement(target) {
    return target.closest("button") || target.closest("a")
  }

  beginDrag(event, visibleCards) {
    this.isDragging = true
    this.hasMoved = false
    this.startX = this.clientX(event)
    this.currentX = this.startX
    this.currentCard = visibleCards[this.currentIndex]
  }

  dragMove(event) {
    if (!this.isDragging) return

    this.currentX = this.clientX(event)
    const delta = this.dragDelta

    if (!this.hasMoved && Math.abs(delta) < 10) return
    this.activateDrag(event, delta)
  }

  activateDrag(event, delta) {
    if (!this.hasMoved) {
      this.hasMoved = true
      this.currentCard.style.transition = "none"
    }

    event.preventDefault()
    this.applyDragTransform(delta)
    this.updateSwipeIndicator(delta)
  }

  applyDragTransform(delta) {
    const rotation = delta * 0.1
    this.currentCard.style.transform = `translateX(${delta}px) rotate(${rotation}deg)`
  }

  updateSwipeIndicator(delta) {
    const isOverThreshold = Math.abs(delta) > SWIPE_THRESHOLD
    this.currentCard.classList.toggle("border-blue-500", isOverThreshold)
    this.currentCard.classList.toggle("border-4", isOverThreshold)
  }

  dragEnd() {
    if (!this.isDragging) return
    this.isDragging = false

    if (!this.hasMoved) return
    this.completeDrag()
  }

  completeDrag() {
    this.clearSwipeIndicator()
    this.currentCard.style.transition = TRANSITION

    Math.abs(this.dragDelta) > SWIPE_THRESHOLD
      ? this.swipeAway()
      : this.snapBack()
  }

  clearSwipeIndicator() {
    this.currentCard.classList.remove("border-blue-500", "border-4")
  }

  snapBack() {
    this.currentCard.style.transform = "scale(1) translateY(0)"
  }

  get dragDelta() {
    return this.currentX - this.startX
  }

  clientX(event) {
    return event.type.includes("touch") ? event.touches[0].clientX : event.clientX
  }

  swipeLeft() {
    if (this.noCardsRemaining) return
    this.animateSwipe(-1)
  }

  swipeRight() {
    if (this.noCardsRemaining) return
    this.animateSwipe(1)
  }

  animateSwipe(direction) {
    const visibleCards = this.visibleCardTargets
    const card = visibleCards[this.currentIndex]
    
    this.dismissCard(card)
    
    const flyOutDistance = window.innerWidth
    const rotation = direction * 30
    
    card.style.transition = "transform 0.3s ease-out, opacity 0.3s ease-out"
    card.style.transform = `translateX(${direction * flyOutDistance}px) rotate(${rotation}deg)`
    card.style.opacity = "0"
    
    setTimeout(() => {
      card.style.display = "none"
      card.style.opacity = ""
      card.style.transform = ""
    }, 300)
  }

  swipeAway() {
    const visibleCards = this.visibleCardTargets
    const card = visibleCards[this.currentIndex]
    
    const direction = this.dragDelta >= 0 ? 1 : -1
    
    this.dismissCard(card)
    
    const flyOutDistance = window.innerWidth
    const rotation = direction * 30
    
    card.style.transition = "transform 0.3s ease-out, opacity 0.3s ease-out"
    card.style.transform = `translateX(${direction * flyOutDistance}px) rotate(${rotation}deg)`
    card.style.opacity = "0"
    
    setTimeout(() => {
      card.style.display = "none"
      card.style.opacity = ""
      card.style.transform = ""
    }, 300)
  }

  dismissCard(card) {
    const recipeId = card.dataset.recipeId
    if (recipeId) {
      this.dismissRecipe(recipeId)
    }

    card.dataset.dismissed = "true"
    this.updateCards()
  }

  get noCardsRemaining() {
    return this.currentIndex >= this.visibleCardTargets.length
  }

  reset() {
    this.clearAllDismissals()

    this.cardTargets.forEach(card => {
      delete card.dataset.dismissed
    })

    this.currentIndex = 0
    this.revealStack()
    this.resetWithoutAnimation()
  }

  revealStack() {
    this.stackTarget.classList.remove("hidden")
    this.emptyStateTarget.classList.add("hidden")
  }

  resetWithoutAnimation() {
    this.cardTargets.forEach(card => card.style.transition = "none")
    setTimeout(() => this.restoreAnimations(), 50)
  }

  restoreAnimations() {
    this.cardTargets.forEach(card => card.style.transition = TRANSITION)
    this.updateCards()
  }

  get remainingCount() {
    return this.visibleCardTargets.length - this.currentIndex
  }
}
