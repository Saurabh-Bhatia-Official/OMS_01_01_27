package com.oms.app.service;

import com.oms.app.dto.ModuleRecordDtos.*;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.ModuleRecord;
import com.oms.app.repository.ModuleRecordRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class ModuleRecordService {
    private final ModuleRecordRepository repository;

    public ModuleRecordService(ModuleRecordRepository repository) {
        this.repository = repository;
    }

    @Transactional(readOnly = true)
    public List<ModuleRecordDto> list(String moduleKey, String officeId) {
        List<ModuleRecord> records = officeId != null && !officeId.isBlank()
                ? repository.findByModuleKeyAndOfficeIdOrderByUpdatedAtDesc(moduleKey, officeId)
                : repository.findByModuleKeyOrderByUpdatedAtDesc(moduleKey);
        return records.stream().map(ModuleRecordDto::from).toList();
    }

    @Transactional
    public ModuleRecordDto create(ModuleRecordRequest request, String actor) {
        ModuleRecord record = new ModuleRecord();
        apply(record, request);
        record.setCreatedBy(actor);
        return ModuleRecordDto.from(repository.save(record));
    }

    @Transactional
    public ModuleRecordDto update(String id, ModuleRecordRequest request) {
        ModuleRecord record = repository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Module record not found: " + id));
        apply(record, request);
        return ModuleRecordDto.from(repository.save(record));
    }

    @Transactional
    public void delete(String id) {
        if (!repository.existsById(id)) {
            throw new ResourceNotFoundException("Module record not found: " + id);
        }
        repository.deleteById(id);
    }

    private void apply(ModuleRecord record, ModuleRecordRequest request) {
        record.setModuleKey(request.moduleKey().trim());
        record.setModuleName(request.moduleName().trim());
        record.setTitle(request.title().trim());
        record.setDescription(request.description());
        record.setStatus(request.status() != null && !request.status().isBlank() ? request.status() : "Open");
        record.setPriority(request.priority() != null && !request.priority().isBlank() ? request.priority() : "Medium");
        record.setOfficeId(request.officeId());
        record.setAssignee(request.assignee());
        record.setOwner(request.owner());
        record.setDueDate(request.dueDate());
        record.setMetadata(request.metadata());
    }
}
