# == Schema Information
#
# Table name: audit_logs
#
#  id          :bigint           not null, primary key
#  action      :string
#  actor_name  :string
#  actor_type  :string
#  associated  :jsonb
#  data        :jsonb
#  description :text
#  effects     :jsonb
#  importance  :string
#  occurred_at :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  actor_id    :integer
#
class AuditLog < ApplicationRecord
  POSSIBLE_EFFECT_KEYS = %w[user purchase supplier cca role budget item training].freeze
  def self.ransackable_attributes(_auth_object = nil)
    %w[associated action occurred_at actor_name actor_type actor_id effects description data importance_order]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end
  # we HAVE to skip sanitize args otherwise silly old ransack treats any IDs that
  # might be 1 or 0 as a boolean and messes up the whole filtering business
  def self.ransackable_scopes_skip_sanitize_args(_auth_object = nil)
    POSSIBLE_EFFECT_KEYS.map { |k| :"trace_#{k}_eq" }
  end
  def self.ransackable_scopes(_auth_object = nil)
    POSSIBLE_EFFECT_KEYS.map { |k| :"trace_#{k}_eq" } + [:with_primary_associated, :with_secondary_associated]
  end
  # Programmatically generate the effects scopes based on the keys so we can have them separated
  # This is needed to nicely interact with the existing filter display code
  # which requires them separate in the url, which it parses
  POSSIBLE_EFFECT_KEYS.each do |key|
    scope :"trace_#{key}_eq", ->(*raw_values) {
      # handle an array or a single value being passed in
      values = raw_values.flatten.reject(&:blank?)
      return all if values.empty?

      conditions = values.map do |val|
        sanitize_sql_for_conditions([
          <<~SQL,
                (effects->>? = ?
                OR (
                    jsonb_typeof(effects->?) = 'array'
                    AND (effects->? @> ?::jsonb OR effects ->? @> ?::jsonb)
                   ))
          SQL
          key, #for the main string based comparison
          val.to_s, # ..
          key, #type check
          key,  #check if value in the array
          val.to_i.to_json, #..
          key, #..
          val.to_s.to_json #..
      ])
      end
      where(conditions.join(" OR "))
    }
  end

  scope :with_primary_associated, ->(*keys) {
    clean_keys = keys.flatten.reject(&:blank?)

    return all if clean_keys.empty?

    where("jsonb_exists_any(associated->'primary', ARRAY[?]::text[])", clean_keys)
  }
  scope :with_secondary_associated, ->(*keys) {
    clean_keys = keys.flatten.reject(&:blank?)

    return all if clean_keys.empty?

    where("jsonb_exists_any(associated, ARRAY[?]::text[])", clean_keys)
  }

  ransacker :importance_order do
    Arel.sql(
      <<~SQL
        CASE importance
        WHEN 'LOW' THEN 1
        WHEN 'MEDIUM' THEN 2
        WHEN 'HIGH' THEN 3
        END
      SQL
    )
  end

end
