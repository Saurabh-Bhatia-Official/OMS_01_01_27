package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.GlobalSearchResultDto;
import com.oms.app.dto.ModuleDtos.SearchHitDto;
import com.oms.app.model.User;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;

@Service
public class SearchService {

    private final OfficeRepository officeRepository;
    private final EmployeeRepository employeeRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final OfficeNoticeRepository noticeRepository;
    private final MediaFileRepository mediaFileRepository;
    private final UserRepository userRepository;

    public SearchService(
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            OfficeNoticeRepository noticeRepository,
            MediaFileRepository mediaFileRepository,
            UserRepository userRepository) {
        this.officeRepository = officeRepository;
        this.employeeRepository = employeeRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.noticeRepository = noticeRepository;
        this.mediaFileRepository = mediaFileRepository;
        this.userRepository = userRepository;
    }

    @Transactional(readOnly = true)
    public GlobalSearchResultDto search(String rawQuery) {
        return searchForUser(rawQuery, null);
    }

    @Transactional(readOnly = true)
    public GlobalSearchResultDto searchForUser(String rawQuery, String username) {
        String q = rawQuery == null ? "" : rawQuery.trim();
        if (q.isEmpty()) {
            return new GlobalSearchResultDto("", 0, List.of());
        }

        boolean isSuperAdmin = false;
        String scopedOfficeId = null;
        if (username != null && !username.isBlank()) {
            User user = userRepository.findByUsernameOrEmailIgnoreCase(username).orElse(null);
            if (user != null) {
                isSuperAdmin = "Super Admin".equalsIgnoreCase(user.getRole());
                if (!isSuperAdmin && user.getOffice() != null) {
                    scopedOfficeId = user.getOffice().getId();
                }
            }
        } else {
            isSuperAdmin = true;
        }

        final String officeFilter = scopedOfficeId;
        List<SearchHitDto> hits = new ArrayList<>();

        if (isSuperAdmin || officeFilter != null) {
            officeRepository.searchOffices(q, "All", PageRequest.of(0, 5)).getContent().stream()
                    .filter(o -> officeFilter == null || officeFilter.equals(o.getId()))
                    .forEach(o -> hits.add(new SearchHitDto(
                            "OFFICE", o.getId(), o.getName(),
                            o.getLocation() + " • Code: " + o.getCode(), o.getStatus())));
        }

        employeeRepository.searchEmployees(officeFilter, q, "All", "All", PageRequest.of(0, 6)).getContent()
                .forEach(e -> hits.add(new SearchHitDto(
                        "EMPLOYEE", e.getId(), e.getFullName(),
                        e.getEmployeeCode() + " • " + e.getDesignation() + " (" + e.getDepartment() + ")", e.getStatus())));

        taskRepository.searchByKeyword(officeFilter, q, PageRequest.of(0, 5)).getContent()
                .forEach(t -> hits.add(new SearchHitDto(
                        "TASK", t.getId(), t.getTitle(),
                        t.getPriority() + " Priority • Due " + t.getDueDate(), t.getStatus())));

        meetingRepository.searchMeetings(officeFilter, q, PageRequest.of(0, 5)).getContent()
                .forEach(m -> hits.add(new SearchHitDto(
                        "MEETING", m.getId(), m.getTitle(),
                        m.getMeetingDate() + " • " + m.getTimeSlot(), m.getMeetingType())));

        noticeRepository.searchNotices(officeFilter, q, PageRequest.of(0, 5)).getContent()
                .forEach(n -> hits.add(new SearchHitDto(
                        "NOTICE", n.getId(), n.getTitle(),
                        n.getDetail(), n.getCategory())));

        mediaFileRepository.searchMedia("All", "All", q, PageRequest.of(0, 5)).getContent().stream()
                .filter(f -> officeFilter == null || f.getOfficeId() == null
                        || officeFilter.equals(f.getOfficeId())
                        || "PUBLIC".equalsIgnoreCase(f.getVisibility()))
                .forEach(f -> hits.add(new SearchHitDto(
                        "DOCUMENT", f.getId(), f.getFileName(),
                        f.getFolder() + " • " + f.getFileType(), f.getFileType())));

        return new GlobalSearchResultDto(q, hits.size(), hits);
    }
}
