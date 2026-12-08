class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def demo_household
    Household.find_by!(slug: Household::DEFAULT_SLUG)
  end

  def parse_money_to_cents(value)
    raw = value.to_s.strip
    normalized = raw.include?(",") ? raw.delete(".").tr(",", ".") : raw
    cents = (BigDecimal(normalized) * 100).round(0).to_i
    raise ArgumentError, "informe um valor maior que zero" unless cents.positive?

    cents
  rescue ArgumentError, TypeError
    raise ArgumentError, "informe um valor válido"
  end

  def parse_optional_money_to_cents(value)
    return if value.blank?

    raw = value.to_s.strip
    normalized = raw.include?(",") ? raw.delete(".").tr(",", ".") : raw
    cents = (BigDecimal(normalized) * 100).round(0).to_i
    raise ArgumentError, "informe um valor não negativo" unless cents >= 0

    cents
  rescue ArgumentError, TypeError
    raise ArgumentError, "informe um valor válido"
  end
end
