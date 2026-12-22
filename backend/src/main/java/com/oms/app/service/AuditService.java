package com.oms.app.service;

import com.oms.app.dto.PagedResponse;
import com.oms.app.model.AuditLog;
import com.oms.app.repository.AuditLogRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class AuditService {

    private final AuditLogRepository auditLogRepository;

    public AuditService(AuditLogRepository auditLogRepository) {
        this.auditLogRepository = auditLogRepository;
    }

    @Transactional
    public void record(String actor, String actorRole, String officeId, String moduleName,
                       String action, String entityType, String entityId,
                       String severity, String summary, String oldValue, String newValue) {
        AuditLog log = new AuditLog();
        log.setActorUsername(actor != null && !actor.isBlank() ? actor : "system");
        log.setActorRole(actorRole);
        log.setOfficeId(officeId);
        log.setModuleName(moduleName != null ? moduleName.toUpperCase() : "SYSTEM");
        log.setAction(action != null ? action.toUpperCase() : "UPDATE");
        log.setEntityType(entityType);
        log.setEntityId(entityId);
        log.setSeverity(severity != null ? severity.toUpperCase() : "INFO");
        log.setSummary(summary != null ? truncate(summary, 500) : action);
        log.setOldValue(oldValue);
        log.setNewValue(newValue);
        auditLogRepository.save(log);
    }

    @Transactional(readOnly = true)
    public PagedResponse<AuditLogDto> search(
            String moduleName, String action, String actor, String officeId,
            String severity, Instant from, Instant to, int page, int size) {
        PageRequest pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)));
        return PagedResponse.from(
                auditLogRepository.searchLogs(moduleName, action, actor, officeId, severity, from, to, pageable)
                        .map(AuditLogDto::from));
    }

    @Transactional(readOnly = true)
    public Map<String, Object> complianceSummary() {
        Instant last24h = Instant.now().minus(24, ChronoUnit.HOURS);
        Instant last30d = Instant.now().minus(30, ChronoUnit.DAYS);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("totalAuditEvents", auditLogRepository.count());
        result.put("eventsLast24Hours", auditLogRepository.countByCreatedAtAfter(last24h));
        result.put("eventsLast30Days", auditLogRepository.countByCreatedAtAfter(last30d));
        result.put("criticalEvents", auditLogRepository.countBySeverityIgnoreCase("CRITICAL"));
        result.put("warningEvents", auditLogRepository.countBySeverityIgnoreCase("WARNING"));
        result.put("securityEvents", auditLogRepository.searchLogs("SECURITY", null, null, null, null, null, null, PageRequest.of(0, 1)).getTotalElements());
        result.put("rbacEvents", auditLogRepository.searchLogs("RBAC", null, null, null, null, null, null, PageRequest.of(0, 1)).getTotalElements());
        return result;
    }

    @Transactional(readOnly = true)
    public byte[] exportCsv(String moduleName, String officeId, Instant from, Instant to) {
        List<AuditLog> logs = auditLogRepository.searchLogs(
                moduleName, null, null, officeId, null, from, to, PageRequest.of(0, 1000)).getContent();
        StringBuilder sb = new StringBuilder();
        sb.append("Timestamp,Actor,Role,OfficeId,Module,Action,Severity,EntityType,EntityId,Summary\n");
        for (AuditLog l : logs) {
            sb.append(csv(String.valueOf(l.getCreatedAt()))).append(',')
              .append(csv(l.getActorUsername())).append(',')
              .append(csv(l.getActorRole())).append(',')
              .append(csv(l.getOfficeId())).append(',')
              .append(csv(l.getModuleName())).append(',')
              .append(csv(l.getAction())).append(',')
              .append(csv(l.getSeverity())).append(',')
              .append(csv(l.getEntityType())).append(',')
              .append(csv(l.getEntityId())).append(',')
              .append(csv(l.getSummary())).append('\n');
        }
        return sb.toString().getBytes(StandardCharsets.UTF_8);
    }

    private String truncate(String s, int max) {
        return s.length() <= max ? s : s.substring(0, max);
    }

    private String csv(String v) {
        if (v == null) return "\"\"";
        return "\"" + v.replace("\"", "\"\"") + "\"";
    }

    public record AuditLogDto(
            String id,
            String actorUsername,
            String actorRole,
            String officeId,
            String moduleName,
            String action,
            String entityType,
            String entityId,
            String severity,
            String summary,
            String oldValue,
            String newValue,
            String ipAddress,
            Instant createdAt
    ) {
        public static AuditLogDto from(AuditLog a) {
            return new AuditLogDto(
                    a.getId(), a.getActorUsername(), a.getActorRole(), a.getOfficeId(),
                    a.getModuleName(), a.getAction(), a.getEntityType(), a.getEntityId(),
                    a.getSeverity(), a.getSummary(), a.getOldValue(), a.getNewValue(),
                    a.getIpAddress(), a.getCreatedAt());
        }
    }
}
