json.total_count @total_count
json.ratings_count @ratings_count
json.total_sent_messages_count @total_sent_messages_count
json.fcr_resolved_count @resolved_counts.fetch(true, 0)
json.fcr_answered_count @resolved_counts.values.sum
