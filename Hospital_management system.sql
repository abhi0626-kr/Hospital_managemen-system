
-- Create Database
CREATE DATABASE hospital_management;
USE hospital_management;

-- Branches Table
CREATE TABLE branches (
    branch_id INT PRIMARY KEY AUTO_INCREMENT,
    branch_name VARCHAR(100) NOT NULL,
    address VARCHAR(255) NOT NULL,
    city VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Departments Table
CREATE TABLE departments (
    dept_id INT PRIMARY KEY AUTO_INCREMENT,
    dept_name VARCHAR(100) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Doctors Table
CREATE TABLE doctors (
    doctor_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    specialization VARCHAR(100),
    dept_id INT,
    branch_id INT,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id),
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

-- Patients Table
CREATE TABLE patients (
    patient_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    date_of_birth DATE,
    gender ENUM('Male', 'Female', 'Other'),
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    address VARCHAR(255),
    emergency_contact VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Time Slots Table
CREATE TABLE time_slots (
    slot_id INT PRIMARY KEY AUTO_INCREMENT,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    day_of_week ENUM('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Doctor Availability Table
CREATE TABLE doctor_availability (
    availability_id INT PRIMARY KEY AUTO_INCREMENT,
    doctor_id INT NOT NULL,
    slot_id INT NOT NULL,
    available_date DATE NOT NULL,
    is_available BOOLEAN DEFAULT TRUE,
    max_appointments INT DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id),
    FOREIGN KEY (slot_id) REFERENCES time_slots(slot_id),
    UNIQUE KEY unique_doctor_slot_date (doctor_id, slot_id, available_date)
);

-- Appointments Table
CREATE TABLE appointments (
    appointment_id INT PRIMARY KEY AUTO_INCREMENT,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    slot_id INT NOT NULL,
    appointment_date DATE NOT NULL,
    status ENUM('Scheduled', 'Completed', 'Cancelled', 'No-Show') DEFAULT 'Scheduled',
    reason TEXT,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id),
    FOREIGN KEY (slot_id) REFERENCES time_slots(slot_id),
    UNIQUE KEY unique_doctor_slot_appointment (doctor_id, slot_id, appointment_date)
);





-- Task-2-------------------------------------------------------------------------------------------------------

-- Insert sample branches
INSERT INTO branches (branch_name, address, city, phone) VALUES
('Main Hospital', 'CkC Nagar', 'Tirupattur', '1234567890'),
('Downtown Clinic', 'Kamaraj Nagar', 'Tirupattur', '0987654321');

-- Insert sample departments
INSERT INTO departments (dept_name, description) VALUES
('Cardiology', 'Heart and cardiovascular care'),
('Neurology', 'Brain and nervous system care'),
('Pediatrics', 'Child healthcare');

-- Insert sample doctors
INSERT INTO doctors (first_name, last_name, specialization, dept_id, branch_id, email, phone) VALUES
('Abhishek', 'K R', 'Cardiologist', 1, 1, 'abhi.shek@hospital.com', '6383221050'),
('Ironman', 'I', 'Neurologist', 2, 1, 'ironman.i@hospital.com', '1234509876'),
('Thor', 'T', 'Pediatrician', 3, 2, 'thor.t@hospital.com', '5432167890');

-- Insert sample time slots
INSERT INTO time_slots (start_time, end_time, day_of_week) VALUES
('09:00:00', '09:30:00', 'Monday'),
('09:30:00', '10:00:00', 'Monday'),
('10:00:00', '10:30:00', 'Monday'),
('14:00:00', '14:30:00', 'Monday'),
('14:30:00', '15:00:00', 'Monday');

-- Insert sample patients
INSERT INTO patients (first_name, last_name, date_of_birth, gender, email, phone, address) VALUES
('Arya', 'stark', '2005-03-15', 'Female', 'Arya@email.com', '555-0301', '123 Main St'),
('John', 'snow', '2006-03-06', 'Male', 'snow@email.com', '555-0302', '456 Oak Ave');

-- Set doctor availability
INSERT INTO doctor_availability (doctor_id, slot_id, available_date, is_available, max_appointments) VALUES
(1, 1, '2024-01-15', TRUE, 1),
(1, 2, '2024-01-15', TRUE, 1),
(2, 3, '2024-01-15', TRUE, 1);





-- 3. Core Business Logic Queries-----------------------------------------------------------------------------------------
SELECT 
    d.first_name, 
    d.last_name,
    ts.start_time, 
    ts.end_time,
    da.available_date,
    da.is_available,
    (SELECT COUNT(*) FROM appointments a 
     WHERE a.doctor_id = d.doctor_id 
     AND a.slot_id = ts.slot_id 
     AND a.appointment_date = da.available_date
     AND a.status != 'Cancelled') as booked_count,
    da.max_appointments
FROM doctor_availability da
JOIN doctors d ON da.doctor_id = d.doctor_id
JOIN time_slots ts ON da.slot_id = ts.slot_id
WHERE d.doctor_id = 1
AND da.available_date = '2024-01-15'
AND da.is_available = TRUE
HAVING booked_count < da.max_appointments;


-- Book Appointment (with conflict check)-------------------------------------------------------------------

START TRANSACTION;

-- Check if slot is available
SELECT @available := 
    (da.is_available = TRUE AND 
    (SELECT COUNT(*) FROM appointments a 
     WHERE a.doctor_id = 1 
     AND a.slot_id = 1 
     AND a.appointment_date = '2024-01-15'
     AND a.status != 'Cancelled') < da.max_appointments)
FROM doctor_availability da
WHERE da.doctor_id = 1 
AND da.slot_id = 1 
AND da.available_date = '2024-01-15';

-- If available, book appointment
INSERT INTO appointments (patient_id, doctor_id, slot_id, appointment_date, reason)
SELECT 1, 1, 1, '2024-01-15', 'Regular checkup'
WHERE @available = TRUE;

COMMIT;


-- Cancel Appointment------------------------------------------------------------------------------------------------

UPDATE appointments 
SET status = 'Cancelled', 
    updated_at = CURRENT_TIMESTAMP
WHERE appointment_id = 1;


-- Reschedule Appointment-----------------------------------------------------------------------------------------------

START TRANSACTION;

-- First cancel current appointment
UPDATE appointments 
SET status = 'Cancelled', 
    updated_at = CURRENT_TIMESTAMP
WHERE appointment_id = 1;

-- Then book new appointment (using the book appointment logic)
-- Check availability for new slot
SELECT @available := 
    (da.is_available = TRUE AND 
    (SELECT COUNT(*) FROM appointments a 
     WHERE a.doctor_id = 1 
     AND a.slot_id = 2 
     AND a.appointment_date = '2024-01-15'
     AND a.status != 'Cancelled') < da.max_appointments)
FROM doctor_availability da
WHERE da.doctor_id = 1 
AND da.slot_id = 2 
AND da.available_date = '2024-01-15';

-- If available, book new appointment
INSERT INTO appointments (patient_id, doctor_id, slot_id, appointment_date, reason)
SELECT 1, 1, 2, '2024-01-15', 'Rescheduled appointment'
WHERE @available = TRUE;

COMMIT;

-- 4. Reporting Queries------------------------  Doctor Workload Report -------------------------------------------------------------------------

SELECT 
    d.doctor_id,
    CONCAT(d.first_name, ' ', d.last_name) as doctor_name,
    COUNT(CASE WHEN a.status = 'Scheduled' THEN 1 END) as scheduled_appointments,
    COUNT(CASE WHEN a.status = 'Completed' THEN 1 END) as completed_appointments,
    COUNT(CASE WHEN a.status = 'No-Show' THEN 1 END) as no_show_appointments,
    COUNT(*) as total_appointments
FROM doctors d
LEFT JOIN appointments a ON d.doctor_id = a.doctor_id
WHERE a.appointment_date BETWEEN '2024-01-01' AND '2024-01-31'
GROUP BY d.doctor_id, doctor_name
ORDER BY total_appointments DESC;




-- Appointment Trends by Department----------------------------------------------------------------
SELECT 
    dept.dept_name,
    COUNT(a.appointment_id) as total_appointments,
    COUNT(CASE WHEN a.status = 'Completed' THEN 1 END) as completed,
    COUNT(CASE WHEN a.status = 'Cancelled' THEN 1 END) as cancelled,
    COUNT(CASE WHEN a.status = 'No-Show' THEN 1 END) as no_shows,
    ROUND((COUNT(CASE WHEN a.status = 'Completed' THEN 1 END) * 100.0 / COUNT(*)), 2) as completion_rate
FROM departments dept
JOIN doctors d ON dept.dept_id = d.dept_id
JOIN appointments a ON d.doctor_id = a.doctor_id
WHERE a.appointment_date BETWEEN '2024-01-01' AND '2024-01-31'
GROUP BY dept.dept_id, dept.dept_name
ORDER BY total_appointments DESC;




-- Daily Appointment Schedule----------------------------------------------------------------------
SELECT 
    a.appointment_date,
    ts.start_time,
    ts.end_time,
    CONCAT(d.first_name, ' ', d.last_name) as doctor_name,
    CONCAT(p.first_name, ' ', p.last_name) as patient_name,
    a.status,
    a.reason
FROM appointments a
JOIN doctors d ON a.doctor_id = d.doctor_id
JOIN patients p ON a.patient_id = p.patient_id
JOIN time_slots ts ON a.slot_id = ts.slot_id
WHERE a.appointment_date = '2024-01-15'
ORDER BY ts.start_time;




-- 5. Utility Queries -------------------------------------------------------------------------------
-- Find Available Time Slots for a Doctor-----------------------------

SELECT 
    ts.slot_id,
    ts.start_time,
    ts.end_time,
    da.available_date
FROM doctor_availability da
JOIN time_slots ts ON da.slot_id = ts.slot_id
WHERE da.doctor_id = 1
AND da.available_date = '2024-01-15'
AND da.is_available = TRUE
AND (SELECT COUNT(*) FROM appointments a 
     WHERE a.doctor_id = da.doctor_id 
     AND a.slot_id = da.slot_id 
     AND a.appointment_date = da.available_date
     AND a.status != 'Cancelled') < da.max_appointments
ORDER BY ts.start_time;




-- Patient Appointment History---------------------------------------------------------------
SELECT 
    a.appointment_date,
    ts.start_time,
    ts.end_time,
    CONCAT(d.first_name, ' ', d.last_name) as doctor_name,
    d.specialization,
    a.status,
    a.reason,
    a.notes
FROM appointments a
JOIN doctors d ON a.doctor_id = d.doctor_id
JOIN time_slots ts ON a.slot_id = ts.slot_id
WHERE a.patient_id = 1
ORDER BY a.appointment_date DESC, ts.start_time DESC;