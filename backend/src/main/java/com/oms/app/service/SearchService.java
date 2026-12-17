package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.GlobalSearchResultDto;
import com.oms.app.dto.ModuleDtos.SearchHitDto;
import com.oms.app.repository.*;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

@Service
public class SearchService {

    private final OfficeRepository officeRepository;
    private final EmployeeRepository employeeRepository;
    private final OfficeTaskRepository taskRepository;
    private final OfficeMeetingRepository meetingRepository;
    private final OfficeNoticeRepository noticeRepository;
    private final MediaFileRepository mediaFileRepository;

    public SearchService(
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository,
            OfficeTaskRepository taskRepository,
            OfficeMeetingRepository meetingRepository,
            OfficeNoticeRepository noticeRepository,
            MediaFileRepository mediaFileRepository) {
        this.officeRepository = officeRepository;
        this.employeeRepository = employeeRepository;
        this.taskRepository = taskRepository;
        this.meetingRepository = meetingRepository;
        this.noticeRepository = noticeRepository;
        this.mediaFileRepository = mediaFileRepository;
    }

    @Transactional(readOnly = true)
    public GlobalSearchResultDto search(String rawQuery) {
        String q = rawQuery == null ? "" : rawQuery.trim();
        if (q.isEmpty()) {
            return new GlobalSearchResultDto("", 0, List.of());
        }
        String lower = q.toLowerCase(Locale.ROOT);
        List<SearchHitDto> hits = new ArrayList<>();

        officeRepository.searchOffices(q, "All", PageRequest.of(0, 5)).getContent()
                .forEach(o -> hits.add(new SearchHitDto(
                        "OFFICE", o.getId(), o.getName(),
                        o.getLocation() + " • Code: " + o.getCode(), o.getStatus())));

        employeeRepository.searchEmployees(null, q, "All", "All", PageRequest.of(0, 6)).getContent()
                .forEach(e -> hits.add(new SearchHitDto(
                        "EMPLOYEE", e.getId(), e.getFullName(),
                        e.getEmployeeCode() + " • " + e.getDesignation() + " (" + e.getDepartment() + ")", e.getStatus())));

        taskRepository.findAllByOrderByCreatedAtDesc(PageRequest.of(0, 30)).getContent().stream()
                .filter(t -> t.getTitle().toLowerCase(Locale.ROOT).contains(lower)
                        || (t.getDescription() != null && t.getDescription().toLowerCase(Locale.ROOT).contains(lower)))
                .limit(5)
                .forEach(t -> hits.add(new SearchHitDto(
                        "TASK", t.getId(), t.getTitle(),
                        t.getPriority() + " Priority • Due " + t.getDueDate(), t.getStatus())));

        meetingRepository.findAllByOrderByMeetingDateAsc(PageRequest.of(0, 30)).getContent().stream()
                .filter(m -> m.getTitle().toLowerCase(Locale.ROOT).contains(lower)
                        || m.getLocationOrDetail().toLowerCase(Locale.ROOT).contains(lower))
                .limit(5)
                .forEach(m -> hits.add(new SearchHitDto(
                        "MEETING", m.getId(), m.getTitle(),
                        m.getMeetingDate() + " • " + m.getTimeSlot(), m.getMeetingType())));

        noticeRepository.findAllByOrderByPublishedAtDesc(PageRequest.of(0, 30)).getContent().stream()
                .filter(n -> n.getTitle().toLowerCase(Locale.ROOT).contains(lower)
                        || n.getDetail().toLowerCase(Locale.ROOT).contains(lower))
                .limit(5)
                .forEach(n -> hits.add(new SearchHitDto(
                        "NOTICE", n.getId(), n.getTitle(),
                        n.getDetail(), n.getCategory())));

        mediaFileRepository.searchMedia("All", "All", q, PageRequest.of(0, 5)).getContent()
                .forEach(f -> hits.add(new SearchHitDto(
                        "DOCUMENT", f.getId(), f.getFileName(),
                        f.getFolder() + " • " + f.getFileType(), f.getFileType())));

        return new GlobalSearchResultDto(q, hits.size(), hits);
    }
}
