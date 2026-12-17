package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.NotificationDto;
import com.oms.app.dto.ModuleDtos.NotificationsFeedDto;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.AppNotification;
import com.oms.app.model.Office;
import com.oms.app.model.User;
import com.oms.app.repository.AppNotificationRepository;
import com.oms.app.repository.UserRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class NotificationService {

    private final AppNotificationRepository notificationRepository;
    private final UserRepository userRepository;

    public NotificationService(
            AppNotificationRepository notificationRepository,
            UserRepository userRepository) {
        this.notificationRepository = notificationRepository;
        this.userRepository = userRepository;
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

    @Transactional(readOnly = true)
    public NotificationsFeedDto getFeed(String username, int limit) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        long unread = notificationRepository.countUnreadForUser(user.getId());
        List<NotificationDto> items = notificationRepository
                .findForUser(user.getId(), PageRequest.of(0, Math.min(50, Math.max(1, limit))))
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
    public int markAllRead(String username) {
        User user = userRepository.findByUsernameOrEmailIgnoreCase(username)
                .orElseThrow(() -> new ResourceNotFoundException("User not found: " + username));
        return notificationRepository.markAllReadForUser(user.getId());
    }
}
