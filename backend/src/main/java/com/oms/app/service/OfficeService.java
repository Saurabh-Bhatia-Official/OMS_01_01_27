package com.oms.app.service;

import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.OfficeRequest;
import com.oms.app.dto.OfficeResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.Office;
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
public class OfficeService {

    private final OfficeRepository officeRepository;
    private final CloudinaryService cloudinaryService;
    private final ActivityService activityService;

    public OfficeService(
            OfficeRepository officeRepository,
            CloudinaryService cloudinaryService,
            ActivityService activityService) {
        this.officeRepository = officeRepository;
        this.cloudinaryService = cloudinaryService;
        this.activityService = activityService;
    }

    @Transactional(readOnly = true)
    public PagedResponse<OfficeResponse> listOffices(
            String search, String status, int page, int size, String sortBy, String sortDir) {
        String safeSort = switch (sortBy == null ? "" : sortBy) {
            case "name", "location", "status", "type", "userCount", "employeeCount", "createdAt" -> sortBy;
            default -> "createdAt";
        };
        Sort.Direction direction = "asc".equalsIgnoreCase(sortDir) ? Sort.Direction.ASC : Sort.Direction.DESC;
        Pageable pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)), Sort.by(direction, safeSort));
        return PagedResponse.from(officeRepository.searchOffices(search, status, pageable).map(OfficeResponse::from));
    }

    @Transactional(readOnly = true)
    public List<OfficeResponse> listSelectableActiveOffices() {
        return officeRepository.findByStatusOrderByCreatedAtDesc("Active")
                .stream()
                .map(OfficeResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public OfficeResponse getById(String id) {
        return OfficeResponse.from(findEntity(id));
    }

    @Transactional(readOnly = true)
    public OfficeResponse getByCode(String code) {
        String clean = code == null ? "" : code.replaceAll("[\\s-]", "").trim();
        Office office = officeRepository.findByCode(clean)
                .orElseThrow(() -> new ResourceNotFoundException("Office not found for code: " + clean));
        return OfficeResponse.from(office);
    }

    @Transactional
    public OfficeResponse create(OfficeRequest request, String actor) {
        String cleanCode = request.code().replaceAll("[\\s-]", "").trim();
        if (officeRepository.existsByCode(cleanCode)) {
            throw new DuplicateResourceException("An office with 12-digit code " + cleanCode + " already exists.");
        }

        Office office = new Office();
        applyRequest(office, request, cleanCode);
        Office saved = officeRepository.save(office);

        activityService.log(
                "Office added",
                saved.getName() + " • " + saved.getLocation(),
                actor,
                "office",
                "SUPER_ADMIN",
                saved
        );
        return OfficeResponse.from(saved);
    }

    @Transactional
    public OfficeResponse update(String id, OfficeRequest request, String actor) {
        Office existing = findEntity(id);
        String cleanCode = request.code().replaceAll("[\\s-]", "").trim();
        if (officeRepository.existsByCodeAndIdNot(cleanCode, id)) {
            throw new DuplicateResourceException("Another office already uses 12-digit code " + cleanCode);
        }

        applyRequest(existing, request, cleanCode);
        Office saved = officeRepository.save(existing);

        activityService.log(
                "Office details updated",
                saved.getName() + " (" + saved.getStatus() + ")",
                actor,
                "office",
                "SUPER_ADMIN",
                saved
        );
        return OfficeResponse.from(saved);
    }

    @Transactional
    public OfficeResponse updateStatus(String id, String status, String actor) {
        Office existing = findEntity(id);
        existing.setStatus("Inactive".equalsIgnoreCase(status) ? "Inactive" : "Active");
        Office saved = officeRepository.save(existing);

        activityService.log(
                "Office status updated",
                saved.getName() + " marked " + saved.getStatus(),
                actor,
                "office",
                "SUPER_ADMIN",
                saved
        );
        return OfficeResponse.from(saved);
    }

    @Transactional
    public void delete(String id, String actor) {
        Office existing = findEntity(id);
        if (existing.getLogoPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getLogoPublicId(), "image");
        }
        String name = existing.getName();
        officeRepository.delete(existing);

        activityService.log(
                "Office removed",
                name + " was deleted from the directory",
                actor,
                "office",
                "SUPER_ADMIN",
                null
        );
    }

    @Transactional
    public OfficeResponse uploadLogo(String id, MultipartFile file, String actor) {
        Office existing = findEntity(id);
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                existing.getLogoPublicId(),
                true,
                file,
                "oms/offices/logos",
                "OFFICE",
                existing.getId(),
                actor
        );
        existing.setLogoUrl(uploaded.secureUrl());
        existing.setLogoPublicId(uploaded.publicId());
        Office saved = officeRepository.save(existing);
        return OfficeResponse.from(saved);
    }

    @Transactional
    public OfficeResponse deleteLogo(String id) {
        Office existing = findEntity(id);
        if (existing.getLogoPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getLogoPublicId(), "image");
            existing.setLogoUrl(null);
            existing.setLogoPublicId(null);
            officeRepository.save(existing);
        }
        return OfficeResponse.from(existing);
    }

    private Office findEntity(String id) {
        return officeRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + id));
    }

    private void applyRequest(Office office, OfficeRequest req, String cleanCode) {
        office.setName(req.name().trim());
        office.setCode(cleanCode);
        office.setLocation(req.location().trim());
        office.setManagerName(req.managerName().trim());
        office.setEmail(req.email().trim().toLowerCase(Locale.ROOT));
        office.setPhone(req.phone().trim());
        if (req.status() != null && !req.status().isBlank()) {
            office.setStatus(req.status().trim());
        }
        if (req.type() != null && !req.type().isBlank()) {
            office.setType(req.type().trim());
        }
        if (req.userCount() != null) {
            office.setUserCount(Math.max(0, req.userCount()));
        }
        if (req.employeeCount() != null) {
            office.setEmployeeCount(Math.max(0, req.employeeCount()));
        }
    }
}
