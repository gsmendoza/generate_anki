#!/usr/bin/env ruby
# frozen_string_literal: true

# Usage:
#   ruby generate_anki.rb "Billy Joel - Movin' Out (Anthony's Song).txt"

require "csv"

file_path = ARGV[0]
abort "Usage: ruby generate_anki.rb <file>" unless file_path && File.exist?(file_path)

output_file = "output.tsv"

content = File.read(file_path)

sections = content.split(/(?=^\[.*?\])/)

cards = []

sections.each do |section_text|
  next unless section_text =~ /^\[(.*?)\]/
  section_name = Regexp.last_match(1).strip

  body = section_text.sub(/^\[.*?\]\s*/, "")
  stanzas = body.split(/\n\s*\n/)
  stanza_count = 0

  stanzas.each_with_index do |stanza, stanza_index|
    raw_lines = stanza.split("\n").map(&:strip)
    lines = raw_lines.reject(&:empty?)
    next if lines.empty?

    stanza_count += 1

    lines.each_with_index do |line, idx|
      # Extract chord from start of line: <Dm> or <G7> etc
      chord = line[/^<([^>]+)>/, 1]
      # Strip chord syntax entirely from visible lyric
      lyric = line.sub(/^<[^>]+>\s*/, "").strip

      # Determine next chord + next lyric
      next_chord = nil
      next_lyric = nil

      if idx + 1 < lines.length
        next_line = lines[idx + 1]
      elsif stanzas[stanza_index + 1]
        next_line = stanzas[stanza_index + 1]
                     .split("\n").map(&:strip)
                     .reject(&:empty?).first
      end

      if next_line
        next_chord = next_line[/^<([^>]+)>/, 1]
        next_lyric = next_line.sub(/^<[^>]+>\s*/, "").strip
      end

      next unless next_lyric

      front = "#{section_name} – Stanza #{stanza_count}\n[#{chord}] #{lyric}"
      back = "[#{next_chord}] #{next_lyric}"

      cards << [front, back]
    end
  end
end

CSV.open(output_file, "w", col_sep: "\t") do |csv|
  csv << ["Front", "Back"]
  cards.each { |card| csv << card }
end

puts "✅ Done! Wrote #{cards.length} cards to #{output_file}"
