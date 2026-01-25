class IngredientNormalizer
  UNITS = %w[
    teaspoon teaspoons tsp
    tablespoon tablespoons tbsp
    cup cups
    ounce ounces oz
    pound pounds lb lbs
    gram grams g
    kilogram kilograms kg
    milliliter milliliters ml
    liter liters l
    pint pints quart quarts gallon gallons
    pinch pinches dash dashes
    clove cloves slice slices
    can cans package packages pkg pkgs
    stick sticks
    fluid fl oz
  ].freeze

  DESCRIPTORS = %w[
    chopped diced minced crushed grated shredded sliced peeled
    softened melted divided sifted beaten frozen thawed drained rinsed
    packed lukewarm warm cold room-temperature
    to taste as needed optional
  ].freeze

  def self.call(ingredient_raw_text)
    s = ingredient_raw_text.to_s.downcase

    s = s.gsub(/\([^)]*\)/, " ")

    s = s.gsub(/[^a-z0-9\s\-]/, " ")

    s = s.gsub(/\A\s*[\d\/\.\-\s¼½¾⅓⅔⅛⅜⅝⅞]+/, " ")

    s = s.split.reject.with_index { |tok, idx|
      idx <= 1 && UNITS.include?(tok)
    }.join(" ")

    words = s.split
    words.reject! { |w| DESCRIPTORS.include?(w) }
    s = words.join(" ")

    s.gsub!(/\s+/, " ")
    s.strip!
    s
  end
end
