USE RikkeiClinicDB;


DELIMITER //

CREATE PROCEDURE PayHospitalFee(IN p_patient_id INT, IN p_amount DECIMAL(18,2))
BEGIN
-- Bước 1: Trừ tien trong ví
UPDATE Wallets SET balance = balance - p_amount WHERE patient_id = p_patient_id;

-- Gia lộp sự cổ hệ thống bắt ngờ xảy ra tại dây (Cúp diện, rot mạng ... )
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loi: Hệ thong gặp sự co mang đột ngột!';

-- Bước 2: Giảm trừ công nợ (Lệnh này không kịp chạy)
UPDATE Patient_Invoices SET total_due = total_due - p_amount WHERE patient_id = p_patient_id;
END //

DELIMITER ;

CALL PayHospitalFee (3,50000);

-- Sau khi sử dụng call để test ta thấy rằng nọ chạy từ trên xuốn dưới nghia là đã trừ tiền và sau đó gặp một sự cố về lỗi mạng hay sập nguồn chẳng hạn , nó trừ tieenf của người dùng nhưng chưa trừ công nợ 
-- điều này dẫn tới việc người dùng đã đóng tiền nhưng công nợ vẫn còn nguyên gây vân đề xấu cho người dùng .alter
-- Đang vi phạm tính Atomicity trong ACID .


drop PROCEDURE PayHospitalFee;

-- code sửa lại : 
DELIMITER //

CREATE PROCEDURE PayHospitalFee(IN p_patient_id INT, IN p_amount DECIMAL(18,2))
BEGIN
	DECLARE EXIT HANDLER FOR SQLEXCEPTION -- CÓ THAM KHẢO , NGHĨA LÀ kHAI BÁO BẤT KÌ LỖI NÀO CỦA SQL TRẢ VỀ NẾU LỖI THÌ SẼ ROLLBACK LẠI TOÀN BỘ QUY TRÌNH 
	BEGIN
		ROLLBACK;
        RESIGNAL; -- báo lại lỗi thêm một lần n , trước đó khi bắt được lỗi đột ngột thì hệ thong đã rollback và sau khi frollbacl thì sdex báo lại lỗi một lần nx 
	END;
    START TRANSACTION ;
    
-- Bước 1: Trừ tien trong ví
UPDATE Wallets SET balance = balance - p_amount WHERE patient_id = p_patient_id;

-- Gia lộp sự cổ hệ thống bắt ngờ xảy ra tại dây (Cúp diện, rot mạng ... )
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loi: Hệ thong gặp sự co mang đột ngột!';

-- Bước 2: Giảm trừ công nợ (Lệnh này không kịp chạy)
UPDATE Patient_Invoices SET total_due = total_due - p_amount WHERE patient_id = p_patient_id;
COMMIT ;
END //
DELIMITER ;
CALL PayHospitalFee (1,50000);


