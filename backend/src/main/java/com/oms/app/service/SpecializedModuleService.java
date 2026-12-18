package com.oms.app.service;

import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Service;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.*;

@Service
public class SpecializedModuleService {
    private final NamedParameterJdbcTemplate jdbc;

    private static final Map<String, String> TABLES = Map.of(
            "leave-policies", "leave_policies",
            "notification-rules", "notification_rules",
            "integrations", "integration_configs",
            "analytics", "workforce_analytics",
            "sessions", "login_sessions",
            "push-devices", "push_devices"
    );

    public SpecializedModuleService(NamedParameterJdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<Map<String, Object>> list(String module, String officeId, String userId) {
        String table = requireTable(module);
        String sql;
        MapSqlParameterSource params = new MapSqlParameterSource();
        if ("sessions".equals(module)) {
            sql = "SELECT * FROM " + table + " WHERE user_id = :userId ORDER BY last_seen_at DESC";
            params.addValue("userId", userId);
        } else if ("push-devices".equals(module)) {
            sql = "SELECT * FROM " + table + " WHERE user_id = :userId ORDER BY last_seen_at DESC";
            params.addValue("userId", userId);
        } else if ("officeId".equals("")) {
            sql = "SELECT * FROM " + table + " ORDER BY created_at DESC";
        } else {
            sql = "SELECT * FROM " + table;
            if (officeId != null && !officeId.isBlank()) {
                sql += " WHERE office_id = :officeId";
                params.addValue("officeId", officeId);
            }
            sql += " ORDER BY created_at DESC";
        }
        return jdbc.queryForList(sql, params);
    }

    public Map<String, Object> create(String module, Map<String, Object> body) {
        String table = requireTable(module);
        Map<String, Object> record = new LinkedHashMap<>(body);
        record.putIfAbsent("id", modulePrefix(module) + UUID.randomUUID());
        record.putIfAbsent("created_at", Timestamp.from(Instant.now()));
        record.putIfAbsent("updated_at", Timestamp.from(Instant.now()));

        Set<String> allowed = allowedColumns(module);
        Map<String, Object> insertValues = new LinkedHashMap<>();
        for (Map.Entry<String, Object> entry : record.entrySet()) {
            if (allowed.contains(entry.getKey())) {
                insertValues.put(entry.getKey(), entry.getValue());
            }
        }
        insertValues.putIfAbsent("id", record.get("id"));

        if ("sessions".equals(module)) {
            insertValues.putIfAbsent("active", true);
            insertValues.putIfAbsent("last_seen_at", Timestamp.from(Instant.now()));
        }
        if ("push-devices".equals(module)) {
            insertValues.putIfAbsent("enabled", true);
            insertValues.putIfAbsent("last_seen_at", Timestamp.from(Instant.now()));
        }

        String columns = String.join(", ", insertValues.keySet());
        String values = ":" + String.join(", :", insertValues.keySet());
        jdbc.update("INSERT INTO " + table + " (" + columns + ") VALUES (" + values + ")",
                new MapSqlParameterSource(insertValues));
        return getById(table, record.get("id").toString());
    }

    public Map<String, Object> update(String module, String id, Map<String, Object> body) {
        String table = requireTable(module);
        Set<String> allowed = allowedColumns(module);
        Map<String, Object> values = new LinkedHashMap<>();
        for (Map.Entry<String, Object> entry : body.entrySet()) {
            if (allowed.contains(entry.getKey()) && !"id".equals(entry.getKey())) {
                values.put(entry.getKey(), entry.getValue());
            }
        }
        if (List.of("leave-policies", "notification-rules", "integrations").contains(module)) {
            values.put("updated_at", Timestamp.from(Instant.now()));
        }
        if (values.isEmpty()) {
            throw new IllegalArgumentException("No editable fields supplied");
        }
        List<String> assignments = new ArrayList<>();
        for (String key : values.keySet()) {
            assignments.add(key + " = :" + key);
        }
        values.put("id", id);
        jdbc.update("UPDATE " + table + " SET " + String.join(", ", assignments) + " WHERE id = :id",
                new MapSqlParameterSource(values));
        return getById(table, id);
    }

    public void delete(String module, String id) {
        jdbc.update("DELETE FROM " + requireTable(module) + " WHERE id = :id",
                new MapSqlParameterSource("id", id));
    }

    public Map<String, Object> revokeSession(String id) {
        MapSqlParameterSource params = new MapSqlParameterSource()
                .addValue("id", id)
                .addValue("now", Timestamp.from(Instant.now()));
        jdbc.update("UPDATE login_sessions SET active = FALSE, revoked_at = :now WHERE id = :id", params);
        return getById("login_sessions", id);
    }

    private Map<String, Object> getById(String table, String id) {
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT * FROM " + table + " WHERE id = :id",
                new MapSqlParameterSource("id", id));
        return rows.isEmpty() ? Collections.emptyMap() : rows.get(0);
    }

    private String requireTable(String module) {
        String table = TABLES.get(module);
        if (table == null) throw new IllegalArgumentException("Unknown specialized module: " + module);
        return table;
    }

    private String modulePrefix(String module) {
        return switch (module) {
            case "leave-policies" -> "levpol-";
            case "notification-rules" -> "nrule-";
            case "integrations" -> "int-";
            case "analytics" -> "ana-";
            case "sessions" -> "ses-";
            case "push-devices" -> "push-";
            default -> "mod-";
        };
    }

    private Set<String> allowedColumns(String module) {
        return switch (module) {
            case "leave-policies" -> Set.of("id", "office_id", "leave_type", "annual_quota",
                    "monthly_accrual", "carry_forward_limit", "encashable", "sandwich_rule", "unpaid", "active",
                    "created_at", "updated_at");
            case "notification-rules" -> Set.of("id", "office_id", "name", "event_type", "channels",
                    "role_scope", "enabled", "template", "created_at", "updated_at");
            case "integrations" -> Set.of("id", "office_id", "provider", "enabled", "config_json",
                    "webhook_secret", "last_sync_at", "sync_status", "created_at", "updated_at");
            case "analytics" -> Set.of("id", "office_id", "period_start", "period_end", "metric_key",
                    "metric_value", "department", "metadata", "created_at");
            case "sessions" -> Set.of("id", "user_id", "ip_address", "user_agent", "active", "last_seen_at",
                    "expires_at", "revoked_at", "created_at");
            case "push-devices" -> Set.of("id", "user_id", "platform", "device_token", "enabled",
                    "last_seen_at", "created_at");
            default -> Set.of("id", "created_at", "updated_at");
        };
    }
}
