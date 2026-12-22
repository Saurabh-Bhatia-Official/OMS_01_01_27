package com.oms.app.service;

import com.oms.app.dto.ModuleDtos.*;
import com.oms.app.exception.BadRequestException;
import com.oms.app.exception.DuplicateResourceException;
import com.oms.app.exception.ResourceNotFoundException;
import com.oms.app.model.*;
import com.oms.app.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.*;

@Service
public class WorkspaceConfigService {

    private final OrganizationSettingsRepository settingsRepository;
    private final HolidayRepository holidayRepository;
    private final ShiftDefinitionRepository shiftRepository;
    private final ShiftRosterRepository rosterRepository;
    private final OfficeRepository officeRepository;
    private final EmployeeRepository employeeRepository;

    public WorkspaceConfigService(
            OrganizationSettingsRepository settingsRepository,
            HolidayRepository holidayRepository,
            ShiftDefinitionRepository shiftRepository,
            ShiftRosterRepository rosterRepository,
            OfficeRepository officeRepository,
            EmployeeRepository employeeRepository) {
        this.settingsRepository = settingsRepository;
        this.holidayRepository = holidayRepository;
        this.shiftRepository = shiftRepository;
        this.rosterRepository = rosterRepository;
        this.officeRepository = officeRepository;
        this.employeeRepository = employeeRepository;
    }

    @Transactional
    public OrganizationSettings getOrCreateSettings(String officeId) {
        if (officeId != null && !officeId.isBlank()) {
            Optional<OrganizationSettings> scoped = settingsRepository.findFirstByOfficeId(officeId);
            if (scoped.isPresent()) {
                return scoped.get();
            }
        }
        return settingsRepository.findFirstByOfficeIsNull().orElseGet(() -> {
            OrganizationSettings def = new OrganizationSettings();
            def.setOrganizationName("OMS Enterprise");
            return settingsRepository.save(def);
        });
    }

    @Transactional
    public WorkspaceSettingsDto getSettingsDto(String officeId) {
        return WorkspaceSettingsDto.from(getOrCreateSettings(officeId));
    }

    @Transactional
    public WorkspaceSettingsDto updateSettings(WorkspaceSettingsRequest req, String actor) {
        OrganizationSettings settings;
        if (req.officeId() != null && !req.officeId().isBlank()) {
            Office office = officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()));
            settings = settingsRepository.findFirstByOfficeId(office.getId())
                    .orElseGet(() -> {
                        OrganizationSettings s = new OrganizationSettings();
                        s.setOffice(office);
                        return s;
                    });
        } else {
            settings = getOrCreateSettings(null);
        }

        if (req.organizationName() != null && !req.organizationName().isBlank()) {
            settings.setOrganizationName(req.organizationName().trim());
        }
        if (req.workingDays() != null && !req.workingDays().isBlank()) {
            settings.setWorkingDays(req.workingDays().trim().toUpperCase(Locale.ROOT));
        }
        if (req.weekendDays() != null) {
            settings.setWeekendDays(req.weekendDays().trim().toUpperCase(Locale.ROOT));
        }
        if (req.defaultShiftStart() != null && !req.defaultShiftStart().isBlank()) {
            validateTimeFormat(req.defaultShiftStart().trim(), "Default shift start");
            settings.setDefaultShiftStart(req.defaultShiftStart().trim());
        }
        if (req.defaultShiftEnd() != null && !req.defaultShiftEnd().isBlank()) {
            validateTimeFormat(req.defaultShiftEnd().trim(), "Default shift end");
            settings.setDefaultShiftEnd(req.defaultShiftEnd().trim());
        }
        if (req.gracePeriodMinutes() != null) {
            settings.setGracePeriodMinutes(Math.max(0, req.gracePeriodMinutes()));
        }
        if (req.halfDayThresholdMinutes() != null) {
            settings.setHalfDayThresholdMinutes(Math.max(15, req.halfDayThresholdMinutes()));
        }
        if (req.defaultCasualLeaves() != null) {
            settings.setDefaultCasualLeaves(Math.max(0, req.defaultCasualLeaves()));
        }
        if (req.defaultSickLeaves() != null) {
            settings.setDefaultSickLeaves(Math.max(0, req.defaultSickLeaves()));
        }
        if (req.timezone() != null && !req.timezone().isBlank()) {
            String tz = req.timezone().trim();
            try {
                ZoneId.of(tz);
            } catch (Exception ex) {
                throw new BadRequestException("Invalid timezone: " + tz);
            }
            settings.setTimezone(tz);
        }
        if (req.backupRetentionDays() != null) {
            settings.setBackupRetentionDays(Math.max(1, req.backupRetentionDays()));
        }
        if (req.autoDailyBackup() != null) {
            settings.setAutoDailyBackup(req.autoDailyBackup());
        }
        settings.setUpdatedBy(actor);
        return WorkspaceSettingsDto.from(settingsRepository.save(settings));
    }

    @Transactional(readOnly = true)
    public List<HolidayDto> listHolidays(String officeId) {
        return holidayRepository.findForOfficeOrGlobal(officeId).stream()
                .map(HolidayDto::from)
                .toList();
    }

    @Transactional
    public HolidayDto createHoliday(HolidayRequest req) {
        Office office = (req.officeId() != null && !req.officeId().isBlank())
                ? officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()))
                : null;
        String cleanName = req.name().trim();
        boolean dup = (office != null)
                ? holidayRepository.existsByOfficeIdAndHolidayDateAndNameIgnoreCase(office.getId(), req.holidayDate(), cleanName)
                : holidayRepository.existsByOfficeIsNullAndHolidayDateAndNameIgnoreCase(req.holidayDate(), cleanName);
        if (dup) {
            throw new DuplicateResourceException("Holiday '" + cleanName + "' already exists on " + req.holidayDate());
        }
        Holiday h = new Holiday();
        h.setOffice(office);
        h.setHolidayDate(req.holidayDate());
        h.setName(cleanName);
        h.setHolidayType(req.holidayType() != null && !req.holidayType().isBlank() ? req.holidayType().trim() : "Public");
        h.setDescription(req.description());
        h.setOptional(req.optional());
        return HolidayDto.from(holidayRepository.save(h));
    }

    @Transactional
    public HolidayDto updateHoliday(String id, HolidayRequest req) {
        Holiday h = holidayRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Holiday not found: " + id));
        if (req.officeId() != null && !req.officeId().isBlank()) {
            h.setOffice(officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId())));
        } else {
            h.setOffice(null);
        }
        h.setHolidayDate(req.holidayDate());
        h.setName(req.name().trim());
        h.setHolidayType(req.holidayType() != null && !req.holidayType().isBlank() ? req.holidayType().trim() : "Public");
        h.setDescription(req.description());
        h.setOptional(req.optional());
        return HolidayDto.from(holidayRepository.save(h));
    }

    @Transactional
    public void deleteHoliday(String id) {
        Holiday h = holidayRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Holiday not found: " + id));
        holidayRepository.delete(h);
    }

    @Transactional(readOnly = true)
    public int calculateWorkingLeaveDays(String officeId, LocalDate start, LocalDate end) {
        OrganizationSettings settings = getOrCreateSettings(officeId);
        Set<DayOfWeek> weekends = parseWeekendDays(settings.getWeekendDays());
        Set<LocalDate> holidayDates = new HashSet<>();
        for (Holiday h : holidayRepository.findBetweenForOffice(officeId, start, end)) {
            if (!h.isOptional()) {
                holidayDates.add(h.getHolidayDate());
            }
        }
        int workingDays = 0;
        LocalDate cur = start;
        while (!cur.isAfter(end)) {
            if (!weekends.contains(cur.getDayOfWeek()) && !holidayDates.contains(cur)) {
                workingDays++;
            }
            cur = cur.plusDays(1);
        }
        return Math.max(1, workingDays);
    }

    @Transactional(readOnly = true)
    public List<ShiftDefinitionDto> listShifts(String officeId) {
        return shiftRepository.findForOffice(officeId).stream()
                .map(ShiftDefinitionDto::from)
                .toList();
    }

    @Transactional
    public ShiftDefinitionDto createShift(ShiftDefinitionRequest req) {
        validateTimeFormat(req.startTime().trim(), "Shift start time");
        validateTimeFormat(req.endTime().trim(), "Shift end time");
        Office office = (req.officeId() != null && !req.officeId().isBlank())
                ? officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()))
                : null;
        ShiftDefinition s = new ShiftDefinition();
        applyShift(s, office, req);
        return ShiftDefinitionDto.from(shiftRepository.save(s));
    }

    @Transactional
    public ShiftDefinitionDto updateShift(String id, ShiftDefinitionRequest req) {
        validateTimeFormat(req.startTime().trim(), "Shift start time");
        validateTimeFormat(req.endTime().trim(), "Shift end time");
        ShiftDefinition s = shiftRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Shift not found: " + id));
        Office office = (req.officeId() != null && !req.officeId().isBlank())
                ? officeRepository.findById(req.officeId())
                    .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()))
                : null;
        applyShift(s, office, req);
        return ShiftDefinitionDto.from(shiftRepository.save(s));
    }

    private void applyShift(ShiftDefinition s, Office office, ShiftDefinitionRequest req) {
        s.setOffice(office);
        s.setName(req.name().trim());
        s.setShiftType(req.shiftType() != null && !req.shiftType().isBlank() ? req.shiftType().trim() : "Standard");
        s.setStartTime(req.startTime().trim());
        s.setEndTime(req.endTime().trim());
        s.setGracePeriodMinutes(req.gracePeriodMinutes() != null ? Math.max(0, req.gracePeriodMinutes()) : 15);
        s.setHalfDayThresholdMinutes(req.halfDayThresholdMinutes() != null ? Math.max(15, req.halfDayThresholdMinutes()) : 120);
        s.setActive(req.active() == null || req.active());
    }

    @Transactional
    public void deleteShift(String id) {
        ShiftDefinition s = shiftRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Shift not found: " + id));
        shiftRepository.delete(s);
    }

    @Transactional(readOnly = true)
    public List<ShiftRosterDto> listRoster(String officeId, LocalDate rosterDate) {
        return rosterRepository.findRoster(officeId, rosterDate).stream()
                .map(ShiftRosterDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<ShiftRosterDto> listRosterRange(String officeId, String employeeId, LocalDate startDate, LocalDate endDate) {
        return rosterRepository.findRosterRange(officeId, employeeId, startDate, endDate).stream()
                .map(ShiftRosterDto::from)
                .toList();
    }

    @Transactional
    public ShiftRosterDto assignRoster(ShiftRosterRequest req) {
        if (rosterRepository.existsByEmployeeIdAndRosterDate(req.employeeId(), req.rosterDate())) {
            throw new DuplicateResourceException("Employee already has a shift assigned for " + req.rosterDate());
        }
        Office office = officeRepository.findById(req.officeId())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId()));
        Employee emp = employeeRepository.findById(req.employeeId())
                .orElseThrow(() -> new ResourceNotFoundException("Employee not found: " + req.employeeId()));
        ShiftDefinition shift = shiftRepository.findById(req.shiftId())
                .orElseThrow(() -> new ResourceNotFoundException("Shift not found: " + req.shiftId()));

        ShiftRoster roster = new ShiftRoster();
        roster.setOffice(office);
        roster.setEmployee(emp);
        roster.setShift(shift);
        roster.setRosterDate(req.rosterDate());
        roster.setCoverageStatus(req.coverageStatus() != null && !req.coverageStatus().isBlank()
                ? req.coverageStatus().trim()
                : "Scheduled");
        roster.setNotes(req.notes());
        return ShiftRosterDto.from(rosterRepository.save(roster));
    }

    @Transactional
    public ShiftRosterDto updateRoster(String id, ShiftRosterRequest req) {
        ShiftRoster roster = rosterRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Roster assignment not found: " + id));
        roster.setOffice(officeRepository.findById(req.officeId())
                .orElseThrow(() -> new ResourceNotFoundException("Office not found: " + req.officeId())));
        roster.setEmployee(employeeRepository.findById(req.employeeId())
                .orElseThrow(() -> new ResourceNotFoundException("Employee not found: " + req.employeeId())));
        roster.setShift(shiftRepository.findById(req.shiftId())
                .orElseThrow(() -> new ResourceNotFoundException("Shift not found: " + req.shiftId())));
        roster.setRosterDate(req.rosterDate());
        roster.setCoverageStatus(req.coverageStatus() != null && !req.coverageStatus().isBlank()
                ? req.coverageStatus().trim() : "Scheduled");
        roster.setNotes(req.notes());
        return ShiftRosterDto.from(rosterRepository.save(roster));
    }

    private void validateTimeFormat(String timeStr, String label) {
        try {
            LocalTime.parse(timeStr);
        } catch (Exception ex) {
            throw new BadRequestException(label + " must be in HH:mm format (e.g. 09:00).");
        }
    }

    @Transactional
    public void deleteRoster(String id) {
        ShiftRoster r = rosterRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Roster assignment not found: " + id));
        rosterRepository.delete(r);
    }

    private Set<DayOfWeek> parseWeekendDays(String weekendDays) {
        Set<DayOfWeek> set = EnumSet.noneOf(DayOfWeek.class);
        if (weekendDays == null || weekendDays.isBlank()) {
            return set;
        }
        for (String token : weekendDays.split(",")) {
            switch (token.trim().toUpperCase(Locale.ROOT)) {
                case "MON", "MONDAY" -> set.add(DayOfWeek.MONDAY);
                case "TUE", "TUESDAY" -> set.add(DayOfWeek.TUESDAY);
                case "WED", "WEDNESDAY" -> set.add(DayOfWeek.WEDNESDAY);
                case "THU", "THURSDAY" -> set.add(DayOfWeek.THURSDAY);
                case "FRI", "FRIDAY" -> set.add(DayOfWeek.FRIDAY);
                case "SAT", "SATURDAY" -> set.add(DayOfWeek.SATURDAY);
                case "SUN", "SUNDAY" -> set.add(DayOfWeek.SUNDAY);
                default -> {}
            }
        }
        return set;
    }
}
