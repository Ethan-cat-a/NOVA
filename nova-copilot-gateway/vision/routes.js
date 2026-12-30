// Scoped to this warm gateway instance. Store deadlines only, never user data.
module.exports = function visionRoutes(now = Date.now) {
  const models = ["openrouter/free", "nvidia/nemotron-3.5-super-vl:free", "google/gemma-4-26b-a4b-it:free"];
  const cooldown = new Map();
  return {
    pick(exclude) {
      const time = now();
      const available = models.find(id => id !== exclude && (cooldown.get(id) || 0) <= time);
      if (available) return available;
      throw Object.assign(new Error("Free vision models are busy. Try again in a minute."), { status: 503 });
    },
    failed(model, error) {
      // Only transient pre-output failures, never client errors, limits or refusals.
      if (models.includes(model) && error.retryable && [502, 503, 504].includes(error.status)) {
        cooldown.set(model, now() + 60_000);
      }
    }
  };
};
