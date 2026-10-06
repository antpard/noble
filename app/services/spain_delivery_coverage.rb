class SpainDeliveryCoverage
  EXCLUDED_PROVINCE_CODES = %w[35 38 51 52].freeze

  def self.covers?(postal_code)
    return false unless postal_code.to_s.match?(/\A\d{5}\z/)

    province_code = postal_code[0, 2]
    province_number = province_code.to_i
    province_number.between?(1, 52) && !EXCLUDED_PROVINCE_CODES.include?(province_code)
  end
end
