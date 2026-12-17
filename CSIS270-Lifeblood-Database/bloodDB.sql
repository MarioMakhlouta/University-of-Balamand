-- --------------------------------------------------------
-- Host:                         127.0.0.1
-- Server version:               11.4.0-MariaDB - mariadb.org binary distribution
-- Server OS:                    Win64
-- HeidiSQL Version:             12.3.0.6589
-- --------------------------------------------------------

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET NAMES utf8 */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;


-- Dumping database structure for blood
CREATE DATABASE IF NOT EXISTS `blood` /*!40100 DEFAULT CHARACTER SET latin1 COLLATE latin1_swedish_ci */;
USE `blood`;

-- Dumping structure for table blood.bloodtransfer
CREATE TABLE IF NOT EXISTS `bloodtransfer` (
  `BloodTransferID` int(11) NOT NULL AUTO_INCREMENT,
  `DonationID` int(11) DEFAULT NULL,
  `RecipientID` int(11) DEFAULT NULL,
  `TransferDate` date NOT NULL,
  PRIMARY KEY (`BloodTransferID`),
  KEY `DonationID` (`DonationID`),
  KEY `RecipientID` (`RecipientID`),
  CONSTRAINT `bloodtransfer_ibfk_1` FOREIGN KEY (`DonationID`) REFERENCES `donation` (`DonationID`),
  CONSTRAINT `bloodtransfer_ibfk_2` FOREIGN KEY (`RecipientID`) REFERENCES `recipient` (`RecipientID`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Dumping data for table blood.bloodtransfer: ~9 rows (approximately)
INSERT INTO `bloodtransfer` (`BloodTransferID`, `DonationID`, `RecipientID`, `TransferDate`) VALUES
	(1, 1, 1, '2024-01-16'),
	(2, 2, 2, '2024-01-21'),
	(3, 3, 3, '2024-01-26'),
	(4, 4, 4, '2024-02-02'),
	(5, 5, 5, '2024-02-11'),
	(6, 6, 6, '2024-02-16'),
	(7, 7, 7, '2024-02-21'),
	(8, 8, 8, '2024-02-26'),
	(9, 9, 9, '2024-03-02');

-- Dumping structure for table blood.bloodtype
CREATE TABLE IF NOT EXISTS `bloodtype` (
  `BloodTypeID` int(11) NOT NULL AUTO_INCREMENT,
  `Type` enum('A','B','AB','O') NOT NULL,
  `RhFactor` enum('Positive','Negative') NOT NULL,
  PRIMARY KEY (`BloodTypeID`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Dumping data for table blood.bloodtype: ~8 rows (approximately)
INSERT INTO `bloodtype` (`BloodTypeID`, `Type`, `RhFactor`) VALUES
	(1, 'A', 'Positive'),
	(2, 'A', 'Negative'),
	(3, 'B', 'Positive'),
	(4, 'B', 'Negative'),
	(5, 'AB', 'Positive'),
	(6, 'AB', 'Negative'),
	(7, 'O', 'Positive'),
	(8, 'O', 'Negative');

-- Dumping structure for table blood.donation
CREATE TABLE IF NOT EXISTS `donation` (
  `DonationID` int(11) NOT NULL AUTO_INCREMENT,
  `DonorID` int(11) DEFAULT NULL,
  `DonationDate` date NOT NULL,
  `Volume` float NOT NULL,
  `HospitalID` int(11) DEFAULT NULL,
  PRIMARY KEY (`DonationID`),
  KEY `DonorID` (`DonorID`),
  KEY `HospitalID` (`HospitalID`),
  CONSTRAINT `donation_ibfk_1` FOREIGN KEY (`DonorID`) REFERENCES `donor` (`DonorID`),
  CONSTRAINT `donation_ibfk_2` FOREIGN KEY (`HospitalID`) REFERENCES `hospital` (`HospitalID`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Dumping data for table blood.donation: ~9 rows (approximately)
INSERT INTO `donation` (`DonationID`, `DonorID`, `DonationDate`, `Volume`, `HospitalID`) VALUES
	(1, 1, '2024-01-15', 500, 1),
	(2, 2, '2024-01-20', 450, 2),
	(3, 3, '2024-01-25', 600, 5),
	(4, 4, '2024-02-01', 550, 2),
	(5, 5, '2024-02-10', 500, 3),
	(6, 6, '2024-02-15', 450, 4),
	(7, 7, '2024-02-20', 700, 5),
	(8, 8, '2024-02-25', 650, 3),
	(9, 9, '2024-03-01', 400, 4);

-- Dumping structure for table blood.donor
CREATE TABLE IF NOT EXISTS `donor` (
  `DonorID` int(11) NOT NULL AUTO_INCREMENT,
  `DName` varchar(100) NOT NULL,
  `DateOfBirth` date NOT NULL,
  `Gender` enum('Male','Female') NOT NULL,
  `BloodTypeID` int(11) DEFAULT NULL,
  `DContactInfo` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`DonorID`),
  KEY `BloodTypeID` (`BloodTypeID`),
  CONSTRAINT `donor_ibfk_1` FOREIGN KEY (`BloodTypeID`) REFERENCES `bloodtype` (`BloodTypeID`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Dumping data for table blood.donor: ~9 rows (approximately)
INSERT INTO `donor` (`DonorID`, `DName`, `DateOfBirth`, `Gender`, `BloodTypeID`, `DContactInfo`) VALUES
	(1, 'John Doe', '1985-02-14', 'Male', 1, '123-456-7890'),
	(2, 'Jane Smith', '1990-07-21', 'Female', 5, '987-654-3210'),
	(3, 'Michael Brown', '1988-11-05', 'Male', 7, 'michael.b@example.com'),
	(4, 'Sarah Johnson', '1995-03-18', 'Female', 8, 'sarah.j@example.com'),
	(5, 'Emily Davis', '2000-05-25', 'Female', 3, 'emily.d@example.com'),
	(6, 'Daniel White', '1992-09-12', 'Male', 2, 'daniel.w@example.com'),
	(7, 'Laura Wilson', '1987-04-09', 'Female', 6, 'laura.w@example.com'),
	(8, 'James Anderson', '1983-01-29', 'Male', 4, 'james.a@example.com'),
	(9, 'Sophia Martinez', '1999-10-14', 'Female', 8, 'sophia.m@example.com');

-- Dumping structure for table blood.hospital
CREATE TABLE IF NOT EXISTS `hospital` (
  `HospitalID` int(11) NOT NULL AUTO_INCREMENT,
  `HName` varchar(100) NOT NULL,
  `HAddress` varchar(255) NOT NULL,
  `HContactInfo` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`HospitalID`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Dumping data for table blood.hospital: ~5 rows (approximately)
INSERT INTO `hospital` (`HospitalID`, `HName`, `HAddress`, `HContactInfo`) VALUES
	(1, 'City General Hospital', '123 Main St, Cityville', 'hospital@citygeneral.com'),
	(2, 'Metro Health Center', '456 Elm St, Metropolis', 'contact@metrohealth.com'),
	(3, 'Riverside Medical', '789 River Rd, Riverside', 'info@riversidemedical.com'),
	(4, 'Mountainview Clinic', '321 Hill Ave, Mountainview', 'support@mountainviewclinic.com'),
	(5, 'Sunnyvale Hospital', '654 Sunset Blvd, Sunnyvale', 'help@sunnyvalehospital.com');

-- Dumping structure for table blood.recipient
CREATE TABLE IF NOT EXISTS `recipient` (
  `RecipientID` int(11) NOT NULL AUTO_INCREMENT,
  `RName` varchar(100) NOT NULL,
  `BloodTypeID` int(11) DEFAULT NULL,
  `Condition` varchar(50) DEFAULT NULL,
  PRIMARY KEY (`RecipientID`),
  KEY `FK_recipient_bloodtype` (`BloodTypeID`),
  CONSTRAINT `FK_recipient_bloodtype` FOREIGN KEY (`BloodTypeID`) REFERENCES `bloodtype` (`BloodTypeID`) ON DELETE NO ACTION ON UPDATE NO ACTION
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;

-- Dumping data for table blood.recipient: ~9 rows (approximately)
INSERT INTO `recipient` (`RecipientID`, `RName`, `BloodTypeID`, `Condition`) VALUES
	(1, 'Alice Green', 1, 'Emergency Surgery'),
	(2, 'Bob White', 7, 'Chronic Anemia'),
	(3, 'Charlie Black', 3, 'Accident Trauma'),
	(4, 'Diana Blue', 5, 'Liver Transplant'),
	(5, 'Ethan Gray', 2, 'Heart Surgery'),
	(6, 'Olivia Brown', 4, 'Kidney Failure'),
	(7, 'Liam Johnson', 6, 'Leukemia'),
	(8, 'Emma Moore', 8, 'Severe Injury'),
	(9, 'Noah Thomas', 8, 'Organ Transplant');

/*!40103 SET TIME_ZONE=IFNULL(@OLD_TIME_ZONE, 'system') */;
/*!40101 SET SQL_MODE=IFNULL(@OLD_SQL_MODE, '') */;
/*!40014 SET FOREIGN_KEY_CHECKS=IFNULL(@OLD_FOREIGN_KEY_CHECKS, 1) */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40111 SET SQL_NOTES=IFNULL(@OLD_SQL_NOTES, 1) */;
