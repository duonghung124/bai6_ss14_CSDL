-- Tham số đầu vào (IN):
-- p_patient_id (INT): Mã bệnh nhân thực hiện mua thiết bị.
-- p_product_id (INT): Mã sản phẩm/thiết bị y tế cần mua.
-- p_quantity (INT): Số lượng thiết bị yêu cầu mua.
-- ham số đầu ra (OUT):
-- p_message (VARCHAR(255)): Chuỗi ký tự trả về thông báo trạng thái kết quả hiển thị lên màn hình.

DROP PROCEDURE IF EXISTS ProcessEquipmentPurchase;

DELIMITER $$

CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_balance DECIMAL(18,2);
    DECLARE v_status VARCHAR(20);
    DECLARE v_total_cost DECIMAL(18,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Thất bại: Sự cố hệ thống bất ngờ. Giao dịch đã được hủy bỏ.';
    END;

    START TRANSACTION;

    SELECT stock, price INTO v_stock, v_price
    FROM Products
    WHERE product_id = p_product_id;

    SELECT balance, status INTO v_balance, v_status
    FROM Wallets
    WHERE patient_id = p_patient_id;

    IF v_stock IS NULL THEN
        ROLLBACK;
        SET p_message = 'Thất bại: Sản phẩm không tồn tại trên hệ thống.';

    ELSEIF v_balance IS NULL THEN
        ROLLBACK;
        SET p_message = 'Thất bại: Tài khoản ví của bệnh nhân không tồn tại.';

    ELSEIF p_quantity > v_stock THEN
        ROLLBACK;
        SET p_message = 'Thất bại: Kho không đủ sản phẩm.';

    ELSEIF v_status = 'Inactive' THEN
        ROLLBACK;
        SET p_message = 'Thất bại: Ví đang bị khóa.';

    ELSE
        SET v_total_cost = p_quantity * v_price;

        IF v_balance < v_total_cost THEN
            ROLLBACK;
            SET p_message = 'Thất bại: Số dư ví không đủ.';
        ELSE

            UPDATE Products
            SET stock = stock - p_quantity
            WHERE product_id = p_product_id;

            UPDATE Wallets
            SET balance = balance - v_total_cost
            WHERE patient_id = p_patient_id;

            COMMIT;
            SET p_message = 'Thành công: Đã xử lý đơn hàng.';
        END IF;
    END IF;

END $$

DELIMITER ;

SET @purchase_msg = '';
CALL ProcessEquipmentPurchase(3, 1, 1, @purchase_msg);
SELECT @purchase_msg AS 'Kết quả Kịch bản 1';
SELECT stock FROM Products WHERE product_id = 1;  
SELECT balance FROM Wallets WHERE patient_id = 3;

CALL ProcessEquipmentPurchase(3, 1, 50, @purchase_msg);
SELECT @purchase_msg AS 'Kết quả Kịch bản 2';
SELECT stock FROM Products WHERE product_id = 1;

CALL ProcessEquipmentPurchase(1, 1, 1, @purchase_msg);
SELECT @purchase_msg AS 'Kết quả Kịch bản 3';
SELECT balance FROM Wallets WHERE patient_id = 1;

UPDATE Wallets SET status = 'Inactive' WHERE patient_id = 3;
CALL ProcessEquipmentPurchase(3, 1, 1, @purchase_msg);
SELECT @purchase_msg AS 'Kết quả Kịch bản 4';