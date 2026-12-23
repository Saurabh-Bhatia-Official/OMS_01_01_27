package com.oms.app.service;

import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.ResourceNotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

@Service
public class DocsApprovalsSurveysService {

    private final JdbcTemplate jdbc;
    private final CloudinaryService cloudinaryService;
    private final AuditService auditService;

    public DocsApprovalsSurveysService(JdbcTemplate jdbc, CloudinaryService cloudinaryService, AuditService auditService) {
        this.jdbc = jdbc;
        this.cloudinaryService = cloudinaryService;
        this.auditService = auditService;
    }

    // --- Module 33: Document Versioning & E-Signatures ---
    @Transactional
    public Map<String, Object> uploadDocumentVersion(String mediaFileId, MultipartFile file, String changeSummary, String actor) {
        List<Map<String, Object>> files = jdbc.queryForList("SELECT id, folder, entity_type, entity_id FROM media_files WHERE id = ?", mediaFileId);
        if (files.isEmpty()) throw new ResourceNotFoundException("Document not found: " + mediaFileId);
        Map<String, Object> f = files.get(0);
        String folder = f.get("folder") != null ? String.valueOf(f.get("folder")) : "oms/documents/versions";
        MediaUploadResponse uploaded = cloudinaryService.uploadDocument(file, folder, "DOCUMENT_VERSION", mediaFileId, actor);
        return createDocumentVersion(mediaFileId, uploaded.fileName(), uploaded.secureUrl(),
                uploaded.publicId(), uploaded.fileSize(), changeSummary, actor);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getDocumentDetails(String mediaFileId) {
        List<Map<String, Object>> files = jdbc.queryForList("SELECT * FROM media_files WHERE id = ?", mediaFileId);
        if (files.isEmpty()) throw new ResourceNotFoundException("Document not found: " + mediaFileId);
        Map<String, Object> res = new LinkedHashMap<>(files.get(0));
        res.put("versions", listDocumentVersions(mediaFileId));
        res.put("signatures", listSignatureRequests(mediaFileId));
        res.put("auditLogs", jdbc.queryForList(
                "SELECT * FROM audit_logs WHERE entity_id = ? ORDER BY created_at DESC LIMIT 50", mediaFileId));
        return res;
    }

    @Transactional
    public Map<String, Object> createDocumentVersion(String mediaFileId, String fileName, String secureUrl,
                                                       String publicId, long fileSize, String changeSummary, String actor) {
        List<Map<String, Object>> files = jdbc.queryForList("SELECT id, version_number FROM media_files WHERE id = ?", mediaFileId);
        if (files.isEmpty()) throw new ResourceNotFoundException("Document not found: " + mediaFileId);
        int nextVer = ((Number) files.get(0).get("version_number")).intValue() + 1;
        String id = "dv-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO document_versions (id, media_file_id, version_number, file_name, secure_url, public_id, file_size, change_summary, uploaded_by)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, mediaFileId, nextVer, fileName.trim(), secureUrl.trim(), publicId, Math.max(0L, fileSize), changeSummary, actor);
        jdbc.update("UPDATE media_files SET version_number = ?, secure_url = ?, file_name = ? WHERE id = ?",
                nextVer, secureUrl.trim(), fileName.trim(), mediaFileId);
        auditService.record(actor, "USER", null, "DOCUMENTS", "NEW_VERSION",
                "MEDIA_FILE", mediaFileId, "INFO", "Created version v" + nextVer + " (" + fileName + ")", "v" + (nextVer - 1), "v" + nextVer);
        return jdbc.queryForMap("SELECT * FROM document_versions WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listDocumentVersions(String mediaFileId) {
        return jdbc.queryForList("SELECT * FROM document_versions WHERE media_file_id = ? ORDER BY version_number DESC", mediaFileId);
    }

    @Transactional
    public Map<String, Object> requestSignature(String mediaFileId, String officeId, String signerName, String signerEmail,
                                                String provider, String message, Instant expiresAt, String actor) {
        List<Map<String, Object>> files = jdbc.queryForList("SELECT id FROM media_files WHERE id = ?", mediaFileId);
        if (files.isEmpty()) throw new ResourceNotFoundException("Document not found: " + mediaFileId);
        String prov = (provider != null && !provider.isBlank()) ? provider.trim().toUpperCase(Locale.ROOT) : "INTERNAL";
        String initialStatus = "INTERNAL".equals(prov) ? "PENDING" : "PENDING_CREDENTIALS";
        String id = "sig-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO signature_requests (id, media_file_id, office_id, requested_by, signer_email, signer_name, provider, status, message, expires_at)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, id, mediaFileId, blankToNull(officeId), actor, signerEmail.trim().toLowerCase(Locale.ROOT),
                signerName.trim(), prov, initialStatus, message, expiresAt);
        auditService.record(actor, "USER", officeId, "SIGNATURES", "REQUEST_SIGNATURE",
                "MEDIA_FILE", mediaFileId, "INFO", "Requested signature from " + signerEmail + " via " + prov, null, initialStatus);
        return jdbc.queryForMap("SELECT * FROM signature_requests WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> updateSignatureStatus(String id, String status) {
        return updateSignatureStatus(id, status, "system");
    }

    @Transactional
    public Map<String, Object> updateSignatureStatus(String id, String status, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT id, media_file_id, status FROM signature_requests WHERE id = ?", id);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Signature request not found: " + id);
        String oldStatus = String.valueOf(rows.get(0).get("status"));
        String mediaFileId = String.valueOf(rows.get(0).get("media_file_id"));
        String norm = status.trim().toUpperCase(Locale.ROOT);
        boolean signed = "SIGNED".equals(norm);
        jdbc.update("UPDATE signature_requests SET status = ?, signed_at = CASE WHEN ? THEN NOW() ELSE signed_at END, updated_at = NOW() WHERE id = ?",
                norm, signed, id);
        auditService.record(actor, "USER", null, "SIGNATURES", "STATUS_CHANGE",
                "MEDIA_FILE", mediaFileId, "INFO", "Signature request " + id + " changed to " + norm, oldStatus, norm);
        return jdbc.queryForMap("SELECT * FROM signature_requests WHERE id = ?", id);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSignatureRequests(String mediaFileId) {
        if (mediaFileId != null && !mediaFileId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM signature_requests WHERE media_file_id = ? ORDER BY created_at DESC", mediaFileId);
        }
        return jdbc.queryForList("SELECT * FROM signature_requests ORDER BY created_at DESC LIMIT 100");
    }

    // --- Module 34: Multi-Level Approval Workflows ---
    @Transactional
    public Map<String, Object> createWorkflow(String officeId, String name, String moduleName, List<Map<String, Object>> steps, String actor) {
        if (steps == null || steps.isEmpty()) throw new BadRequestException("At least one approval step is required.");
        String wfId = "awf-" + UUID.randomUUID();
        jdbc.update("INSERT INTO approval_workflows (id, office_id, name, module_name, is_active, created_by) VALUES (?, ?, ?, ?, TRUE, ?)",
                wfId, blankToNull(officeId), name.trim(), moduleName.trim().toUpperCase(Locale.ROOT), actor);
        int order = 1;
        for (Map<String, Object> s : steps) {
            jdbc.update("INSERT INTO approval_steps (id, workflow_id, step_order, step_name, approver_role, approver_user_id) VALUES (?, ?, ?, ?, ?, ?)",
                    "astp-" + UUID.randomUUID(), wfId, order++,
                    String.valueOf(s.getOrDefault("stepName", "Approval Level " + (order - 1))),
                    s.get("approverRole") != null ? String.valueOf(s.get("approverRole")) : null,
                    s.get("approverUserId") != null ? blankToNull(String.valueOf(s.get("approverUserId"))) : null);
        }
        Map<String, Object> res = new LinkedHashMap<>(jdbc.queryForMap("SELECT * FROM approval_workflows WHERE id = ?", wfId));
        res.put("steps", jdbc.queryForList("SELECT * FROM approval_steps WHERE workflow_id = ? ORDER BY step_order ASC", wfId));
        return res;
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listWorkflows(String moduleName) {
        List<Map<String, Object>> wfs = (moduleName != null && !moduleName.isBlank())
                ? jdbc.queryForList("SELECT * FROM approval_workflows WHERE UPPER(module_name) = UPPER(?) ORDER BY created_at DESC", moduleName)
                : jdbc.queryForList("SELECT * FROM approval_workflows ORDER BY created_at DESC");
        List<Map<String, Object>> out = new ArrayList<>();
        for (Map<String, Object> wf : wfs) {
            Map<String, Object> copy = new LinkedHashMap<>(wf);
            copy.put("steps", jdbc.queryForList("SELECT * FROM approval_steps WHERE workflow_id = ? ORDER BY step_order ASC", wf.get("id")));
            out.add(copy);
        }
        return out;
    }

    @Transactional
    public Map<String, Object> startApprovalInstance(String workflowId, String officeId, String referenceId, String summary, String requester) {
        List<Map<String, Object>> wfs = jdbc.queryForList("SELECT * FROM approval_workflows WHERE id = ?", workflowId);
        if (wfs.isEmpty()) throw new ResourceNotFoundException("Approval workflow not found: " + workflowId);
        Integer stepCount = jdbc.queryForObject("SELECT COUNT(*) FROM approval_steps WHERE workflow_id = ?", Integer.class, workflowId);
        int totalSteps = stepCount == null || stepCount == 0 ? 1 : stepCount;
        String id = "ain-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO approval_instances (id, workflow_id, office_id, module_name, reference_id, requester_username, current_step_order, total_steps, status, summary)
                VALUES (?, ?, ?, ?, ?, ?, 1, ?, 'Pending', ?)
                """, id, workflowId, blankToNull(officeId), wfs.get(0).get("module_name"), referenceId.trim(), requester, totalSteps, summary);
        return jdbc.queryForMap("SELECT * FROM approval_instances WHERE id = ?", id);
    }

    @Transactional
    public Map<String, Object> actOnApprovalInstance(String instanceId, String decision, String comments, String actor) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM approval_instances WHERE id = ?", instanceId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Approval instance not found: " + instanceId);
        Map<String, Object> inst = rows.get(0);
        if (!"Pending".equalsIgnoreCase(String.valueOf(inst.get("status")))) {
            throw new BadRequestException("Approval instance is already finalized (" + inst.get("status") + ").");
        }
        int curStep = ((Number) inst.get("current_step_order")).intValue();
        int totalSteps = ((Number) inst.get("total_steps")).intValue();
        String normDecision = "REJECT".equalsIgnoreCase(decision) || "Rejected".equalsIgnoreCase(decision) ? "Rejected" : "Approved";

        jdbc.update("INSERT INTO approval_actions (id, instance_id, step_order, actor_username, decision, comments) VALUES (?, ?, ?, ?, ?, ?)",
                "aac-" + UUID.randomUUID(), instanceId, curStep, actor, normDecision, comments);

        if ("Rejected".equals(normDecision)) {
            jdbc.update("UPDATE approval_instances SET status = 'Rejected', updated_at = NOW() WHERE id = ?", instanceId);
        } else if (curStep >= totalSteps) {
            jdbc.update("UPDATE approval_instances SET status = 'Approved', updated_at = NOW() WHERE id = ?", instanceId);
        } else {
            jdbc.update("UPDATE approval_instances SET current_step_order = ?, updated_at = NOW() WHERE id = ?", curStep + 1, instanceId);
        }
        Map<String, Object> updated = new LinkedHashMap<>(jdbc.queryForMap("SELECT * FROM approval_instances WHERE id = ?", instanceId));
        updated.put("actions", jdbc.queryForList("SELECT * FROM approval_actions WHERE instance_id = ? ORDER BY acted_at ASC", instanceId));
        return updated;
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listApprovalInstances(String status) {
        if (status != null && !status.isBlank()) {
            return jdbc.queryForList("SELECT * FROM approval_instances WHERE LOWER(status) = LOWER(?) ORDER BY created_at DESC", status);
        }
        return jdbc.queryForList("SELECT * FROM approval_instances ORDER BY created_at DESC LIMIT 200");
    }

    // --- Module 35: Employee Engagement & Pulse Surveys ---
    @Transactional
    public Map<String, Object> createSurvey(String officeId, String title, String description, boolean anonymous, LocalDate closesAt,
                                            List<Map<String, Object>> questions, String actor) {
        String sId = "srv-" + UUID.randomUUID();
        jdbc.update("""
                INSERT INTO pulse_surveys (id, office_id, title, description, is_anonymous, status, closes_at, created_by)
                VALUES (?, ?, ?, ?, ?, 'Active', ?, ?)
                """, sId, blankToNull(officeId), title.trim(), description, anonymous, closesAt, actor);
        int order = 1;
        if (questions != null) {
            for (Map<String, Object> q : questions) {
                jdbc.update("INSERT INTO survey_questions (id, survey_id, question_order, prompt, question_type, options_csv) VALUES (?, ?, ?, ?, ?, ?)",
                        "sq-" + UUID.randomUUID(), sId, order++,
                        String.valueOf(q.get("prompt")),
                        String.valueOf(q.getOrDefault("questionType", "RATING")).toUpperCase(Locale.ROOT),
                        q.get("optionsCsv") != null ? String.valueOf(q.get("optionsCsv")) : null);
            }
        }
        return getSurveyWithQuestions(sId);
    }

    @Transactional(readOnly = true)
    public List<Map<String, Object>> listSurveys(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            return jdbc.queryForList("SELECT * FROM pulse_surveys WHERE office_id IS NULL OR office_id = ? ORDER BY created_at DESC", officeId);
        }
        return jdbc.queryForList("SELECT * FROM pulse_surveys ORDER BY created_at DESC");
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getSurveyWithQuestions(String surveyId) {
        List<Map<String, Object>> rows = jdbc.queryForList("SELECT * FROM pulse_surveys WHERE id = ?", surveyId);
        if (rows.isEmpty()) throw new ResourceNotFoundException("Survey not found: " + surveyId);
        Map<String, Object> res = new LinkedHashMap<>(rows.get(0));
        res.put("questions", jdbc.queryForList("SELECT * FROM survey_questions WHERE survey_id = ? ORDER BY question_order ASC", surveyId));
        return res;
    }

    @Transactional
    public Map<String, Object> submitSurveyResponses(String surveyId, String username, List<Map<String, Object>> answers) {
        Map<String, Object> survey = getSurveyWithQuestions(surveyId);
        boolean anon = Boolean.TRUE.equals(survey.get("is_anonymous"));
        String userId = anon ? null : jdbc.queryForObject(
                "SELECT id FROM users WHERE LOWER(username) = LOWER(?) OR LOWER(email) = LOWER(?)", String.class, username, username);
        int count = 0;
        for (Map<String, Object> a : answers) {
            Integer rating = a.get("ratingValue") instanceof Number n ? n.intValue() : null;
            String text = a.get("answerText") != null ? String.valueOf(a.get("answerText")) : null;
            jdbc.update("INSERT INTO survey_responses (id, survey_id, question_id, respondent_user_id, rating_value, answer_text) VALUES (?, ?, ?, ?, ?, ?)",
                    "sres-" + UUID.randomUUID(), surveyId, String.valueOf(a.get("questionId")), userId, rating, text);
            count++;
        }
        return Map.of("surveyId", surveyId, "submittedAnswers", count);
    }

    @Transactional(readOnly = true)
    public Map<String, Object> getSurveyResults(String surveyId) {
        Map<String, Object> survey = getSurveyWithQuestions(surveyId);
        List<Map<String, Object>> stats = jdbc.queryForList("""
                SELECT q.id AS question_id, q.prompt, q.question_type,
                       COUNT(r.id) AS response_count,
                       ROUND(AVG(r.rating_value)::numeric, 2) AS avg_rating
                FROM survey_questions q
                LEFT JOIN survey_responses r ON r.question_id = q.id
                WHERE q.survey_id = ?
                GROUP BY q.id, q.prompt, q.question_type, q.question_order
                ORDER BY q.question_order ASC
                """, surveyId);
        return Map.of("surveyId", surveyId, "title", survey.get("title"), "results", stats);
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
