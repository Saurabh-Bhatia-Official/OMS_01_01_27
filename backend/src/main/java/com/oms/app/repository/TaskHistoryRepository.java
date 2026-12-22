package com.oms.app.repository;

import com.oms.app.model.TaskHistory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TaskHistoryRepository extends JpaRepository<TaskHistory, String> {
    List<TaskHistory> findByTaskIdOrderByCreatedAtDesc(String taskId);
}
