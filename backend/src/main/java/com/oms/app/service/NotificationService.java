package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.NotificationDto;
import com.oms.app.dto.ModuleDtos.NotificationsFeedDto;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.exception.UnauthorizedException;
import com.oms.app.model.AppNotification;
import com.oms.app.model.Office;
import com.oms.app.model.User;
import com.oms.app.repository.AppNotificationRepository;
import com.oms.app.repository.OfficeRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class NotificationService {

    private final AppNotificationRepository notificationRepository;
    private final UserRepository userRepository;
    private final OfficeRepository officeRepository;

    public NotificationService(
            AppNotificationRepository notificationRepository,
            UserRepository userRepository,
            OfficeRepository officeRepository) {
        this.notificationRepository = notificationRepository;
        this.userRepository = userRepository;
        this.officeRepository = officeRepository;
    }

    @Transactional
    public void notify(User user, Office office, String title, String message,
                       String category, String referenceType, String referenceId) {
        AppNotification n = new AppNotification();
        n.setUser(user);
        n.setOffice(office);
        n.setTitle(title);
        n.setMessage(message);
        n.setCategory(category != null ? category : "SYSTEM");
        n.setReferenceType(referenceType);
        n.setReferenceId(referenceId);
        notificationRepository.save(n);
    }

    @Transactional
    public NotificationDto broadcast(String userId, String officeId, String title, String message, String category) {
        User targetUser = (userId != null && !userId.isBlank())
                ? userRepository.findById(userId)
                    .orElseThrow(() -> new ResourceNotFoundException("User not found: " + userId))
                : null;
        Office office = (officeId != null && !officeId.isBlank())
                ? officeRepository.findById(officeId)
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + officeId))
                : null;
        AppNotification n = new AppNotification();
        n.setUser(targetUser);
        n.setOffice(office);
        n.setTitle(title.trim());
        n.setMessage(message.trim());
        n.setCategory(category != null && !category.isBlank() ? category.trim().toUpperCase() : "SYSTEM");
        return NotificationDto.from(notificationRepository.save(n));
    }

    @Transactional(readOnly = true)
    public NotificationsFeedDto getFeed(String username, int limit) {
        return getFeedFiltered(username, null, false, 0, limit);
    }

    @Transactional(readOnly = true)
    public NotificationsFeedDto getFeedFiltered(String username, String category, boolean unreadOnly, int page, int limit) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        long unread = notificationRepository.countUnreadForUser(user.getId());
        List<NotificationDto> items = notificationRepository
                .findForUserFiltered(user.getId(), category, unreadOnly,
                        PageRequest.of(Math.max(0, page), Math.min(100, Math.max(1, limit))))
                .getContent()
                .stream()
                .map(NotificationDto::from)
                .toList();
        return new NotificationsFeedDto(unread, items);
    }

    @Transactional
    public NotificationDto markRead(String notificationId) {
        AppNotification n = notificationRepository.findById(notificationId)
                .orElseThrow(() -> new ResourceNotFoundException("Notification not found: " + notificationId));
        n.setRead(true);
        return NotificationDto.from(notificationRepository.save(n));
    }

    @Transactional
    public NotificationDto markReadForUser(String notificationId, String username) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        AppNotification n = notificationRepository.findById(notificationId)
                .orElseThrow(() -> new ResourceNotFoundException("Notification not found: " + notificationId));
        if (n.getUser() != null && !n.getUser().getId().equals(user.getId())
                && !"Super Admin".equalsIgnoreCase(user.getRole())) {
            throw new UnauthorizedException("You cannot modify another user's notification.");
        }
        n.setRead(true);
        return NotificationDto.from(notificationRepository.save(n));
    }

    @Transactional
    public void deleteForUser(String notificationId, String username) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        AppNotification n = notificationRepository.findById(notificationId)
                .orElseThrow(() -> new ResourceNotFoundException("Notification not found: " + notificationId));
        if (n.getUser() != null && !n.getUser().getId().equals(user.getId())
                && !"Super Admin".equalsIgnoreCase(user.getRole())) {
            throw new UnauthorizedException("You cannot delete another user's notification.");
        }
        notificationRepository.delete(n);
    }

    @Transactional
    public int markAllRead(String username) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        return notificationRepository.markAllReadForUser(user.getId());
    }
}
