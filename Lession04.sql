/*
1. Phân tích kỹ thuật
Số lượng Trigger: 02 Trigger (một cho INSERT và một cho UPDATE).
Thời điểm kích hoạt: BEFORE (Chúng ta phải kiểm tra sự tồn tại của lịch trùng trước khi dữ liệu được ghi xuống đĩa).
Mệnh đề WHERE để xử lý ngoại lệ:
Điều kiện trùng: doctor_id = NEW.doctor_id AND appointment_date = NEW.appointment_date.
Ngoại lệ 1 (Bỏ qua lịch đã hủy): Thêm điều kiện status <> 'Cancelled'.
Ngoại lệ 2 (Tránh tự trùng với chính mình khi UPDATE): Thêm điều kiện appointment_id <> NEW.appointment_id.
*/
DELIMITER //

CREATE TRIGGER trg_PreventDoubleBooking_Insert
BEFORE INSERT ON Appointments
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM Appointments
        WHERE doctor_id = NEW.doctor_id 
          AND appointment_date = NEW.appointment_date
          AND status <> 'Cancelled'
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    END IF;
END //

DELIMITER ;

DELIMITER //

CREATE TRIGGER trg_PreventDoubleBooking_Update
BEFORE UPDATE ON Appointments
FOR EACH ROW
BEGIN
    IF EXISTS (
        SELECT 1 FROM Appointments
        WHERE doctor_id = NEW.doctor_id 
          AND appointment_date = NEW.appointment_date
          AND status <> 'Cancelled'
          -- Ngoại lệ 2: Không so sánh với chính bản ghi đang cập nhật
          AND appointment_id <> NEW.appointment_id 
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    END IF;
END //

DELIMITER ;

INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES (201, 1, 101, '2026-12-25 08:00:00', 'Pending');

-- Thử chèn lịch mới trùng giờ với ca 104
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES (202, 2, 101, '2026-06-10 08:30:00', 'Pending');

-- Ca 106 của bác sĩ 101 vào lúc 2026-05-02 10:00:00 đã bị Cancelled.
-- Thử chèn ca mới vào đúng giờ đó:
INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
VALUES (203, 3, 101, '2026-05-02 10:00:00', 'Pending');

-- Cập nhật ca 104 từ Pending sang Completed (vẫn giữ nguyên giờ cũ)
UPDATE Appointments 
SET status = 'Completed' 
WHERE appointment_id = 104;
