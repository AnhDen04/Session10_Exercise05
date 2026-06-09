-- 1. Tạo bảng khách hàng
CREATE TABLE customers
(
    id      BIGSERIAL PRIMARY KEY,
    name    VARCHAR(150) NOT NULL,
    email   VARCHAR(150),
    phone   VARCHAR(20),
    address TEXT
);

-- 2. Tạo bảng customers_log
CREATE TABLE customers_log
(
    log_id      BIGSERIAL PRIMARY KEY,
    customer_id BIGINT,
    operation   VARCHAR(10),
    old_data    JSONB,
    new_data    JSONB,
    changed_by  VARCHAR(100),
    change_time TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

--Viết Function Trigger bằng PL/pgSQL
CREATE OR REPLACE FUNCTION log_customer_changes()
    RETURNS TRIGGER
    LANGUAGE plpgsql
AS
$$
BEGIN
    -- Kiểm tra loại thao tác (Event) đang diễn ra
    IF TG_OP = 'INSERT' THEN
        INSERT INTO customers_log (customer_id, operation, old_data, new_data, changed_by)
        VALUES (NEW.id, TG_OP, NULL, to_jsonb(NEW), current_user);

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO customers_log (customer_id, operation, old_data, new_data, changed_by)
        VALUES (NEW.id, TG_OP, to_jsonb(OLD), to_jsonb(NEW), current_user);

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO customers_log (customer_id, operation, old_data, new_data, changed_by)
        VALUES (OLD.id, TG_OP, to_jsonb(OLD), NULL, current_user);
    END IF;

    RETURN NULL;
END;
$$;

--Tạo Trigger gắn với bảng customers
CREATE TRIGGER trg_log_customers_audit
    AFTER INSERT OR UPDATE OR DELETE
    ON customers
    FOR EACH ROW
EXECUTE FUNCTION log_customer_changes();

--Thực hành thêm/sửa/xóa dữ liệu, kiểm tra log chính xác

--1. Thêm khách hàng mới (INSERT)
INSERT INTO customers (name, email, phone, address)
VALUES ('Trần Trọng Tín', 'tin.tran@email.com', '0901234567', 'Hà Nội');
-- Kiểm tra Log (Sẽ thấy 1 dòng log INSERT, old_data = NULL)

--2. Cập nhật thông tin (UPDATE):Nhân viên thay đổi số điện thoại của khách hàng.
UPDATE customers
SET phone   = '0999999999',
    address = 'TP.HCM'
WHERE id = 1;
-- Kiểm tra Log (Sẽ thấy dòng log UPDATE thứ 2, ghi rõ dữ liệu cũ và mới)

-- Xóa khách hàng (DELETE)
DELETE
FROM customers
WHERE id = 1;
-- Kiểm tra Log (Sẽ thấy dòng log DELETE thứ 3, new_data = NULL)

SELECT *
FROM customers_log;