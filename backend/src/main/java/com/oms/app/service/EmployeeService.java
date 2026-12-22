package com.oms.app.service;

import com.oms.app.dto.EmployeeRequest;
import com.oms.app.dto.EmployeeResponse;
import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.Employee;
import com.oms.app.model.Office;
import com.oms.app.repository.EmployeeRepository;
import com.oms.app.repository.OfficeRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.Locale;

@Service
public class EmployeeService {

    private final EmployeeRepository employeeRepository;
    private final OfficeRepository officeRepository;
    private final CloudinaryService cloudinaryService;
    private final ActivityService activityService;

    public EmployeeService(
            EmployeeRepository employeeRepository,
            OfficeRepository officeRepository,
            CloudinaryService cloudinaryService,
            ActivityService activityService) {
        this.employeeRepository = employeeRepository;
        this.officeRepository = officeRepository;
        this.cloudinaryService = cloudinaryService;
        this.activityService = activityService;
    }

    @Transactional(readOnly = true)
    public PagedResponse<EmployeeResponse> listEmployees(
            String officeId, String search, String department, String status,
            int page, int size, String sortBy, String sortDir) {
        String safeSort = switch (sortBy == null ? "" : sortBy) {
            case "employeeCode", "fullName", "designation", "department", "status", "createdAt" -> sortBy;
            default -> "createdAt";
        };
        Sort.Direction direction = "asc".equalsIgnoreCase(sortDir) ? Sort.Direction.ASC : Sort.Direction.DESC;
        Pageable pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)), Sort.by(direction, safeSort));
        return PagedResponse.from(
                employeeRepository.searchEmployees(officeId, search, department, status, pageable)
                        .map(EmployeeResponse::from));
    }

    @Transactional(readOnly = true)
    public List<String> listDepartments(String officeId) {
        return employeeRepository.findDistinctDepartments(officeId);
    }

    @Transactional(readOnly = true)
    public EmployeeResponse getById(String id) {
        return EmployeeResponse.from(findEntity(id));
    }

    @Transactional
    public EmployeeResponse create(EmployeeRequest request, String actor) {
        String code = request.employeeCode().trim().toUpperCase(Locale.ROOT);
        String email = request.email().trim().toLowerCase(Locale.ROOT);

        if (employeeRepository.existsByEmployeeCodeIgnoreCase(code)) {
            throw new DuplicateResourceException("Employee ID already exists: " + code);
        }
        if (employeeRepository.existsByEmailIgnoreCase(email)) {
            throw new DuplicateResourceException("Employee email already exists: " + email);
        }

        Office office = officeRepository.findById(request.officeId().trim())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + request.officeId()));

        Employee employee = new Employee();
        applyRequest(employee, request, code, email, office);
        Employee saved = employeeRepository.save(employee);

        office.setEmployeeCount(office.getEmployeeCount() + 1);
        officeRepository.save(office);

        activityService.log(
                "Employee onboarded",
                saved.getFullName() + " joined " + saved.getDepartment(),
                actor,
                "employee",
                "OFFICE",
                office
        );
        return EmployeeResponse.from(saved);
    }

    @Transactional
    public EmployeeResponse update(String id, EmployeeRequest request, String actor) {
        Employee existing = findEntity(id);
        String code = request.employeeCode().trim().toUpperCase(Locale.ROOT);
        String email = request.email().trim().toLowerCase(Locale.ROOT);

        if (employeeRepository.existsByEmployeeCodeIgnoreCaseAndIdNot(code, id)) {
            throw new DuplicateResourceException("Employee ID already exists: " + code);
        }
        if (employeeRepository.existsByEmailIgnoreCaseAndIdNot(email, id)) {
            throw new DuplicateResourceException("Employee email already exists: " + email);
        }

        Office oldOffice = existing.getOffice();
        Office office = officeRepository.findById(request.officeId().trim())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + request.officeId()));

        if (request.reportingManagerId() != null && request.reportingManagerId().trim().equals(id)) {
            throw new com.oms.app.exception.BadRequestException("An employee cannot be their own reporting manager.");
        }

        applyRequest(existing, request, code, email, office);
        Employee saved = employeeRepository.save(existing);

        if (oldOffice != null && !oldOffice.getId().equals(office.getId())) {
            if (oldOffice.getEmployeeCount() > 0) {
                oldOffice.setEmployeeCount(oldOffice.getEmployeeCount() - 1);
                officeRepository.save(oldOffice);
            }
            office.setEmployeeCount(office.getEmployeeCount() + 1);
            officeRepository.save(office);
        }

        activityService.log(
                "Employee record updated",
                saved.getFullName() + " (" + saved.getDesignation() + ")",
                actor,
                "employee",
                "OFFICE",
                office
        );
        return EmployeeResponse.from(saved);
    }

    @Transactional
    public void delete(String id, String actor) {
        Employee existing = findEntity(id);
        if (existing.getPhotoPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getPhotoPublicId(), "image");
        }
        if (existing.getDocumentPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getDocumentPublicId(), "raw");
        }

        Office office = existing.getOffice();
        String fullName = existing.getFullName();
        String code = existing.getEmployeeCode();
        employeeRepository.delete(existing);

        if (office != null && office.getEmployeeCount() > 0) {
            office.setEmployeeCount(office.getEmployeeCount() - 1);
            officeRepository.save(office);
        }

        activityService.log(
                "Employee record removed",
                fullName + " (" + code + ") removed",
                actor,
                "employee",
                "OFFICE",
                office
        );
    }

    @Transactional
    public EmployeeResponse uploadPhoto(String id, MultipartFile file, String actor) {
        Employee existing = findEntity(id);
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                existing.getPhotoPublicId(),
                true,
                file,
                "oms/employees/photos",
                "EMPLOYEE",
                existing.getId(),
                actor
        );
        existing.setPhotoUrl(uploaded.secureUrl());
        existing.setPhotoPublicId(uploaded.publicId());
        return EmployeeResponse.from(employeeRepository.save(existing));
    }

    @Transactional
    public EmployeeResponse deletePhoto(String id) {
        Employee existing = findEntity(id);
        if (existing.getPhotoPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getPhotoPublicId(), "image");
            existing.setPhotoUrl(null);
            existing.setPhotoPublicId(null);
            employeeRepository.save(existing);
        }
        return EmployeeResponse.from(existing);
    }

    @Transactional
    public EmployeeResponse uploadDocument(String id, MultipartFile file, String actor) {
        Employee existing = findEntity(id);
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                existing.getDocumentPublicId(),
                false,
                file,
                "oms/employees/documents",
                "EMPLOYEE",
                existing.getId(),
                actor
        );
        existing.setDocumentUrl(uploaded.secureUrl());
        existing.setDocumentPublicId(uploaded.publicId());
        existing.setDocumentName(uploaded.fileName());
        return EmployeeResponse.from(employeeRepository.save(existing));
    }

    @Transactional
    public EmployeeResponse deleteDocument(String id) {
        Employee existing = findEntity(id);
        if (existing.getDocumentPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getDocumentPublicId(), "raw");
            existing.setDocumentUrl(null);
            existing.setDocumentPublicId(null);
            existing.setDocumentName(null);
            employeeRepository.save(existing);
        }
        return EmployeeResponse.from(existing);
    }

    private Employee findEntity(String id) {
        return employeeRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Employee not found: " + id));
    }

    private void applyRequest(Employee emp, EmployeeRequest req, String code, String email, Office office) {
        emp.setEmployeeCode(code);
        emp.setFullName(req.fullName().trim());
        emp.setDesignation(req.designation().trim());
        emp.setDepartment(req.department().trim());
        emp.setEmail(email);
        emp.setPhone(req.phone().trim());
        emp.setShift(req.shift().trim());
        emp.setStatus(req.status() != null && !req.status().isBlank() ? req.status().trim() : "Active");
        emp.setOffice(office);
        if (req.reportingManagerId() != null && !req.reportingManagerId().isBlank()) {
            String mgrId = req.reportingManagerId().trim();
            emp.setReportingManagerId(mgrId);
            String resolvedName = req.reportingManagerName();
            if (resolvedName == null || resolvedName.isBlank()) {
                resolvedName = employeeRepository.findById(mgrId)
                        .map(Employee::getFullName)
                        .orElse(null);
            }
            emp.setReportingManagerName(resolvedName);
        } else {
            emp.setReportingManagerId(null);
            emp.setReportingManagerName(req.reportingManagerName() != null && !req.reportingManagerName().isBlank()
                    ? req.reportingManagerName().trim()
                    : null);
        }
    }
}
