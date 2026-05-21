USE RikkeiClinicDB;

/*
- Thiết kế giao tiếp giữa Procedure
	Procedure phụ: FindAvailableBed
Input
	p_department_id → IN
Output
	p_bed_id → OUT
Giải thích

Procedure Master (EmergencyAdmission) sẽ dùng tham số OUT
để "hứng" mã giường được Procedure phụ trả về.

Sau khi gọi:
	Nếu có giường → v_bed_id chứa mã giường
	Nếu không có → v_bed_id = NULL
*/

-- PROCEDURE PHỤ: TÌM GIƯỜNG TRỐNG

DROP PROCEDURE IF EXISTS FindAvailableBed;

DELIMITER //
CREATE PROCEDURE FindAvailableBed(
    IN p_department_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_department_id
      AND patient_id IS NULL
    LIMIT 1;

END //
DELIMITER ;

-- PROCEDURE MASTER: NHẬP VIỆN KHẨN CẤP
DROP PROCEDURE IF EXISTS EmergencyAdmission;

DELIMITER //
CREATE PROCEDURE EmergencyAdmission(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_department_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_bed_id INT;
    DECLARE v_count INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Loi he thong: Giao dich da bi huy';
    END;

    START TRANSACTION;

    SELECT COUNT(*)
    INTO v_count
    FROM Departments
    WHERE dept_id = p_department_id;

    IF v_count = 0 THEN

        SET p_message = 'Tu choi: Khoa khong ton tai';
        ROLLBACK;

    ELSE

        SELECT COUNT(*)
        INTO v_count
        FROM Beds
        WHERE patient_id = p_patient_id;

        IF v_count > 0 THEN
            SET p_message = 'Tu choi: Benh nhan dang luu tru';
            ROLLBACK;
        ELSE

            CALL FindAvailableBed(
                p_department_id,
                v_bed_id
            );

            IF v_bed_id IS NULL THEN
                SET p_message =
                'Tu choi: Khoa hien da het giuong';
                ROLLBACK;
            ELSE

                INSERT INTO Appointments(
                    appointment_id,
                    patient_id,
                    doctor_id,
                    appointment_date,
                    status
                )
                VALUES(
                    FLOOR(RAND()*100000),
                    p_patient_id,
                    p_doctor_id,
                    p_appointment_date,
                    'Pending'
                );

                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = v_bed_id;

                COMMIT;

                SET p_message = CONCAT(
                    'Nhap vien thanh cong - Bed ID: ',
                    v_bed_id
                );
            END IF;
        END IF;
    END IF;
END //

DELIMITER ;

-- CASE 1 — Nhập viện thành công
CALL EmergencyAdmission(3,101,'2026-07-10 08:00:00',2,@msg);
SELECT @msg;

-- CASE 2 — Hết giường trống
CALL EmergencyAdmission(3,101,'2026-07-11 09:00:00',3,@msg);
SELECT @msg;

-- CASE 3 — Bệnh nhân đang nội trú
CALL EmergencyAdmission(1,102,'2026-07-12 10:00:00',2,@msg);
SELECT @msg; 

-- CASE 4 — Khoa không tồn tại
CALL EmergencyAdmission(3,101,'2026-07-13 11:00:00',99,@msg);
SELECT @msg; 

