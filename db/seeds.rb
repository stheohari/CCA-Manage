# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: "Star Wars" }, { name: "Lord of the Rings" }])
#   Character.create(name: "Luke", movie: movies.first)

# Note for seeded accounts: password must be 6 characters or more
User.where(email: 'obrooks1@sheffield.ac.uk').first_or_create!(
  password: 'owenowen',
  password_confirmation: 'owenowen'
)
