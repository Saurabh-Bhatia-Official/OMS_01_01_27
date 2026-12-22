package com.oms.app.service;

import com.oms.app.dto.MediaUploadResponse;
import com.oms.app.dto.PagedResponse;
import com.oms.app.dto.UserRequest;
import com.oms.app.dto.UserResponse;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.Office;
import com.oms.app.model.User;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.util.Locale;

@Service
public class UserService {

    private final UserRepository userRepository;
    private final OfficeRepository officeRepository;
    private final PasswordEncoder passwordEncoder;
    private final CloudinaryService cloudinaryService;
    private final ActivityService activityService;

    public UserService(
            UserRepository userRepository,
            OfficeRepository officeRepository,
            PasswordEncoder passwordEncoder,
            CloudinaryService cloudinaryService,
            ActivityService activityService) {
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
        this.passwordEncoder = passwordEncoder;
        this.cloudinaryService = cloudinaryService;
        this.activityService = activityService;
    }

    @Transactional(readOnly = true)
    public PagedResponse<UserResponse> listUsers(
            String search, String role, String status, int page, int size, String sortBy, String sortDir) {
        String safeSort = switch (sortBy == null ? "" : sortBy) {
            case "fullName", "username", "email", "role", "status", "lastLogin", "createdAt" -> sortBy;
            default -> "createdAt";
        };
        Sort.Direction direction = "asc".equalsIgnoreCase(sortDir) ? Sort.Direction.ASC : Sort.Direction.DESC;
        Pageable pageable = PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, size)), Sort.by(direction, safeSort));
        return PagedResponse.from(userRepository.searchUsers(search, role, status, pageable).map(UserResponse::from));
    }

    @Transactional(readOnly = true)
    public UserResponse getById(String id) {
        return UserResponse.from(findEntity(id));
    }

    @Transactional
    public UserResponse create(UserRequest request, String actor) {
        String username = request.username().trim().toLowerCase(Locale.ROOT);
        String email = request.email().trim().toLowerCase(Locale.ROOT);

        if (userRepository.existsByUsernameIgnoreCase(username)) {
            throw new DuplicateResourceException("Username already exists: " + username);
        }
        if (userRepository.existsByEmailIgnoreCase(email)) {
            throw new DuplicateResourceException("Email already exists: " + email);
        }
        String rawPassword = (request.password() == null || request.password().isBlank())
                ? "User@123"
                : request.password();
        if (rawPassword.length() < 6) {
            throw new BadRequestException("Password must be at least 6 characters.");
        }

        Office office = resolveOffice(request.officeId(), request.officeName());

        User user = new User();
        user.setFullName(request.fullName().trim());
        user.setUsername(username);
        user.setEmail(email);
        user.setPasswordHash(passwordEncoder.encode(rawPassword));
        user.setRole(request.role() != null && !request.role().isBlank() ? request.role().trim() : "Staff");
        user.setOffice(office);
        user.setOfficeName(office != null
                ? office.getName()
                : (request.officeName() != null && !request.officeName().isBlank()
                    ? request.officeName().trim()
                    : "Headquarters (India)"));
        user.setStatus(request.status() != null && !request.status().isBlank() ? request.status().trim() : "Active");

        User saved = userRepository.save(user);
        if (office != null) {
            office.setUserCount(office.getUserCount() + 1);
            officeRepository.save(office);
        }

        activityService.log(
                "User account created",
                saved.getFullName() + " (" + saved.getRole() + ") • " + saved.getOfficeName(),
                actor,
                "user",
                "SUPER_ADMIN",
                office
        );
        return UserResponse.from(saved);
    }

    @Transactional
    public UserResponse update(String id, UserRequest request, String actor) {
        User existing = findEntity(id);
        String username = request.username().trim().toLowerCase(Locale.ROOT);
        String email = request.email().trim().toLowerCase(Locale.ROOT);

        if (userRepository.existsByUsernameIgnoreCaseAndIdNot(username, id)) {
            throw new DuplicateResourceException("Username already exists: " + username);
        }
        if (userRepository.existsByEmailIgnoreCaseAndIdNot(email, id)) {
            throw new DuplicateResourceException("Email already exists: " + email);
        }

        Office office = resolveOffice(request.officeId(), request.officeName());

        existing.setFullName(request.fullName().trim());
        existing.setUsername(username);
        existing.setEmail(email);
        if (request.password() != null && !request.password().isBlank()) {
            if (request.password().length() < 6) {
                throw new BadRequestException("Password must be at least 6 characters.");
            }
            existing.setPasswordHash(passwordEncoder.encode(request.password()));
        }
        if (request.role() != null && !request.role().isBlank()) {
            existing.setRole(request.role().trim());
        }
        if (office != null) {
            existing.setOffice(office);
            existing.setOfficeName(office.getName());
        } else if (request.officeName() != null && !request.officeName().isBlank()) {
            existing.setOfficeName(request.officeName().trim());
        }
        if (request.status() != null && !request.status().isBlank()) {
            existing.setStatus(request.status().trim());
        }

        User saved = userRepository.save(existing);
        activityService.log(
                "User account updated",
                saved.getFullName() + " (" + saved.getRole() + " • " + saved.getStatus() + ")",
                actor,
                "user",
                "SUPER_ADMIN",
                saved.getOffice()
        );
        return UserResponse.from(saved);
    }

    @Transactional
    public UserResponse updateStatus(String id, String status, String actor) {
        User existing = findEntity(id);
        existing.setStatus("Suspended".equalsIgnoreCase(status) ? "Suspended" : "Active");
        User saved = userRepository.save(existing);

        activityService.log(
                "User status updated",
                saved.getFullName() + " marked " + saved.getStatus(),
                actor,
                "user",
                "SUPER_ADMIN",
                saved.getOffice()
        );
        return UserResponse.from(saved);
    }

    @Transactional
    public void delete(String id, String actor) {
        User existing = findEntity(id);
        if (existing.getAvatarPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getAvatarPublicId(), "image");
        }
        Office office = existing.getOffice();
        String fullName = existing.getFullName();
        userRepository.delete(existing);

        if (office != null && office.getUserCount() > 0) {
            office.setUserCount(office.getUserCount() - 1);
            officeRepository.save(office);
        }

        activityService.log(
                "User removed",
                fullName + " removed from directory",
                actor,
                "user",
                "SUPER_ADMIN",
                office
        );
    }

    @Transactional
    public UserResponse uploadAvatar(String id, MultipartFile file, String actor) {
        User existing = findEntity(id);
        verifyAvatarOwnership(existing, actor);
        MediaUploadResponse uploaded = cloudinaryService.replaceOrUploadAsset(
                existing.getAvatarPublicId(),
                true,
                file,
                "oms/users/avatars",
                "USER",
                existing.getId(),
                actor
        );
        existing.setAvatarUrl(uploaded.secureUrl());
        existing.setAvatarPublicId(uploaded.publicId());
        return UserResponse.from(userRepository.save(existing));
    }

    @Transactional
    public UserResponse deleteAvatar(String id) {
        User existing = findEntity(id);
        if (existing.getAvatarPublicId() != null) {
            cloudinaryService.deleteByPublicId(existing.getAvatarPublicId(), "image");
            existing.setAvatarUrl(null);
            existing.setAvatarPublicId(null);
            userRepository.save(existing);
        }
        return UserResponse.from(existing);
    }

    @Transactional
    public UserResponse deleteAvatar(String id, String actor) {
        User existing = findEntity(id);
        verifyAvatarOwnership(existing, actor);
        return deleteAvatar(id);
    }

    private void verifyAvatarOwnership(User target, String actor) {
        if (actor == null || actor.isBlank()) {
            throw new com.oms.app.exception.UnauthorizedException("Authentication required.");
        }
        if (target.getUsername().equalsIgnoreCase(actor) || target.getEmail().equalsIgnoreCase(actor)) {
            return;
        }
        User caller = userRepository.findByUsernameOrEmailIgnoreCase(actor).orElse(null);
        if (caller == null || !"Super Admin".equalsIgnoreCase(caller.getRole())) {
            throw new com.oms.app.exception.UnauthorizedException("You can only manage your own avatar.");
        }
    }

    private User findEntity(String id) {
        return userRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + id));
    }

    private Office resolveOffice(String officeId, String officeName) {
        if (officeId != null && !officeId.isBlank()) {
            return officeRepository.findById(officeId)
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId));
        }
        if (officeName != null && !officeName.isBlank()) {
            return officeRepository.findAll().stream()
                    .filter(o -> o.getName().equalsIgnoreCase(officeName.trim()))
                    .findFirst()
                    .orElse(null);
        }
        return null;
    }
}
