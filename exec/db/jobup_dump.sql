-- MySQL dump 10.13  Distrib 8.4.10, for Linux (x86_64)
--
-- Host: localhost    Database: jobup
-- ------------------------------------------------------
-- Server version	8.4.10

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `jobup`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `jobup` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `jobup`;

--
-- Table structure for table `ai_job`
--

DROP TABLE IF EXISTS `ai_job`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `ai_job` (
  `id` varchar(36) COLLATE utf8mb4_unicode_ci NOT NULL,
  `type` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `input_key` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL,
  `result_json` longtext COLLATE utf8mb4_unicode_ci,
  `error_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` datetime(6) NOT NULL,
  `updated_at` datetime(6) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_ai_job_status_created_at` (`status`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `ai_job`
--

LOCK TABLES `ai_job` WRITE;
/*!40000 ALTER TABLE `ai_job` DISABLE KEYS */;
/*!40000 ALTER TABLE `ai_job` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `application`
--

DROP TABLE IF EXISTS `application`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `application` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '동률(같은 시각) 신청의 보조 정렬 기준 겸용',
  `job_post_id` bigint NOT NULL COMMENT 'FK -> job_post.id',
  `member_id` bigint NOT NULL COMMENT 'FK -> member.id, 신청한 근로자',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'CONFIRMED(확정) / WAITING(대기) / CANCELED(취소)',
  `applied_at` datetime(6) NOT NULL COMMENT '신청 시각(서버 기준, 마이크로초) — 선착순·대기 순번의 유일한 기준. 재신청(재활성화) 시 갱신됨',
  `offer_expires_at` datetime(6) DEFAULT NULL COMMENT '승계 제안 수락 마감시각 (OFFERED일 때만 값 존재, 제안 후 5분)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_application_job_post_member` (`job_post_id`,`member_id`),
  KEY `fk_application_member` (`member_id`),
  CONSTRAINT `fk_application_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `fk_application_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_application_status` CHECK ((`status` in (_utf8mb4'CONFIRMED',_utf8mb4'WAITING',_utf8mb4'OFFERED',_utf8mb4'CANCELED')))
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공고 지원(신청)';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `application`
--

LOCK TABLES `application` WRITE;
/*!40000 ALTER TABLE `application` DISABLE KEYS */;
/*!40000 ALTER TABLE `application` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `attendance_code`
--

DROP TABLE IF EXISTS `attendance_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `attendance_code` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `job_post_id` bigint NOT NULL,
  `code_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '(CHECK_IN, CHECK_OUT)',
  `code` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '코드별 구분 코드',
  `revoked_at` datetime DEFAULT NULL COMMENT '코드 만료된 시간',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`),
  UNIQUE KEY `uq_attendance_code_job_type` (`job_post_id`,`code_type`),
  CONSTRAINT `fk_attendance_code_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `ck_code_type` CHECK ((`code_type` in (_utf8mb4'CHECK_IN',_utf8mb4'CHECK_OUT')))
) ENGINE=InnoDB AUTO_INCREMENT=23 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공고별 출/퇴근 고유 코드';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `attendance_code`
--

LOCK TABLES `attendance_code` WRITE;
/*!40000 ALTER TABLE `attendance_code` DISABLE KEYS */;
INSERT INTO `attendance_code` VALUES (13,8,'CHECK_IN','VLYXK6KFC5XLZWKWFTZ4U74D3E',NULL,'2026-08-04 01:50:30'),(14,8,'CHECK_OUT','JZBCO3AITNN47D5V3YYIX627F4',NULL,'2026-08-04 01:50:30'),(15,9,'CHECK_IN','3T74ZTHAXQPYVMOMN4IC5AYIWI',NULL,'2026-08-04 02:28:35'),(16,9,'CHECK_OUT','4D4NAMVZB47QAXHVUMTOPBKV6Q',NULL,'2026-08-04 02:28:35');
/*!40000 ALTER TABLE `attendance_code` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `attendance_record`
--

DROP TABLE IF EXISTS `attendance_record`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `attendance_record` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `job_post_id` bigint NOT NULL,
  `worker_id` bigint NOT NULL,
  `check_in_at` datetime DEFAULT NULL COMMENT '출근 시간',
  `check_out_at` datetime DEFAULT NULL COMMENT '퇴근 시간',
  `status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'NOT_STARTED' COMMENT '출퇴근 상태',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `survey_requested_at` datetime(6) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_attendance_record_job_post_worker` (`job_post_id`,`worker_id`),
  KEY `fk_attendance_record_member` (`worker_id`),
  CONSTRAINT `fk_attendance_record_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `fk_attendance_record_member` FOREIGN KEY (`worker_id`) REFERENCES `member` (`id`),
  CONSTRAINT `check_in_before_check_out` CHECK ((`check_in_at` <= `check_out_at`)),
  CONSTRAINT `ck_status` CHECK ((`status` in (_utf8mb4'NOT_STARTED',_utf8mb4'IN_PROGRESS',_utf8mb4'COMPLETED',_utf8mb4'NO_SHOW')))
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='출/퇴근 기록';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `attendance_record`
--

LOCK TABLES `attendance_record` WRITE;
/*!40000 ALTER TABLE `attendance_record` DISABLE KEYS */;
INSERT INTO `attendance_record` VALUES (16,8,1,NULL,NULL,'NOT_STARTED','2026-08-06 00:51:16','2026-08-06 00:51:16',NULL);
/*!40000 ALTER TABLE `attendance_record` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `certification`
--

DROP TABLE IF EXISTS `certification`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `certification` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '자격증 이름',
  PRIMARY KEY (`id`),
  UNIQUE KEY `name` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=122 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='자격증';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `certification`
--

LOCK TABLES `certification` WRITE;
/*!40000 ALTER TABLE `certification` DISABLE KEYS */;
INSERT INTO `certification` VALUES (94,'GTQ 1급'),(95,'GTQ 2급'),(117,'HSK'),(93,'ITQ'),(115,'JLPT'),(116,'JPT'),(113,'OPIc'),(114,'TEPS'),(111,'TOEIC'),(112,'TOEIC Speaking'),(119,'TOPIK(한국어능력시험)'),(118,'TSC'),(71,'가스기능사'),(46,'간호사'),(45,'간호조무사'),(79,'건강운동관리사'),(2,'건설업 기초안전보건교육 이수증'),(73,'건축물위생관리사'),(68,'경비지도사'),(29,'고소작업대(차량탑재형) 운전교육 이수증'),(104,'관광통역안내사'),(103,'국내여행안내사'),(21,'굴착기운전기능사'),(22,'기중기운전기능사'),(77,'노인스포츠지도사'),(84,'동력수상레저기구조종면허 1급'),(85,'동력수상레저기구조종면허 2급'),(23,'로더운전기능사'),(25,'롤러운전기능사'),(61,'미용사(네일)'),(62,'미용사(메이크업)'),(59,'미용사(일반)'),(60,'미용사(피부)'),(38,'바리스타 1급'),(39,'바리스타 2급'),(57,'반려동물관리사'),(58,'반려동물미용사'),(17,'버스운전자격'),(53,'베이비시터 자격'),(1,'보건증(건강진단결과서)'),(49,'보육교사 1급'),(50,'보육교사 2급'),(51,'보육교사 3급'),(34,'복어조리기능사'),(24,'불도저운전기능사'),(47,'사회복지사 1급'),(48,'사회복지사 2급'),(52,'산후관리사'),(74,'생활스포츠지도사 1급'),(75,'생활스포츠지도사 2급'),(108,'서비스경영자격(SMAT) 1급'),(109,'서비스경영자격(SMAT) 2급'),(110,'서비스경영자격(SMAT) 3급'),(7,'성희롱예방교육 이수증'),(64,'세탁기능사'),(41,'소믈리에'),(65,'소방안전관리자 1급'),(66,'소방안전관리자 2급'),(67,'소방안전관리자 3급'),(80,'수상인명구조요원(라이프가드)'),(81,'수영지도자'),(83,'스쿠버다이빙 자격'),(82,'스키·스노보드 지도자'),(72,'승강기기능사'),(3,'식품위생교육 수료증'),(5,'신임경비원 교육 이수증'),(31,'양식조리기능사'),(42,'영양사'),(44,'요양보호사'),(92,'워드프로세서'),(15,'원동기장치자전거면허'),(100,'웹디자인기능사'),(4,'위생교육 수료증'),(43,'위생사'),(70,'위험물기능사'),(76,'유소년스포츠지도사'),(101,'유통관리사 2급'),(102,'유통관리사 3급'),(55,'응급구조사 1급'),(56,'응급구조사 2급'),(6,'응급처치·심폐소생술(CPR) 수료증'),(63,'이용사'),(33,'일식조리기능사'),(78,'장애인스포츠지도사'),(54,'장애인활동지원사'),(19,'저상버스운전자격'),(69,'전기기능사'),(98,'전산세무 2급'),(96,'전산회계 1급'),(97,'전산회계 2급'),(8,'제1종 대형면허'),(9,'제1종 보통면허'),(12,'제1종 특수면허(구난차)'),(10,'제1종 특수면허(대형견인차)'),(11,'제1종 특수면허(소형견인차)'),(13,'제2종 보통면허'),(14,'제2종 소형면허'),(35,'제과기능사'),(36,'제빵기능사'),(37,'조주기능사'),(32,'중식조리기능사'),(20,'지게차운전기능사'),(26,'천장크레인운전기능사'),(86,'초경량비행장치조종자증명(드론) 1종'),(87,'초경량비행장치조종자증명(드론) 2종'),(88,'초경량비행장치조종자증명(드론) 3종'),(89,'초경량비행장치조종자증명(드론) 4종'),(40,'커피조리사'),(105,'컨벤션기획사 2급'),(28,'컨테이너크레인운전기능사'),(99,'컴퓨터그래픽스운용기능사'),(90,'컴퓨터활용능력 1급'),(91,'컴퓨터활용능력 2급'),(27,'타워크레인운전기능사'),(18,'택시운전자격'),(107,'텔레마케팅관리사'),(121,'한국수어통역사'),(120,'한국어교원 2급'),(30,'한식조리기능사'),(106,'호텔서비스사'),(16,'화물운송종사자격');
/*!40000 ALTER TABLE `certification` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `district`
--

DROP TABLE IF EXISTS `district`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `district` (
  `sigungu_code` char(5) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시군구 코드 5자리 (법정동코드 앞 5자리)',
  `sido` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시도명 (juso 표기 그대로)',
  `sigungu` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시군구명',
  PRIMARY KEY (`sigungu_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='행정구역(시군구)';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `district`
--

LOCK TABLES `district` WRITE;
/*!40000 ALTER TABLE `district` DISABLE KEYS */;
INSERT INTO `district` VALUES ('29110','전남광주통합특별시','동구'),('29140','전남광주통합특별시','서구'),('29155','전남광주통합특별시','남구'),('29170','전남광주통합특별시','북구'),('29200','전남광주통합특별시','광산구'),('46170','전남광주통합특별시','나주시'),('46710','전남광주통합특별시','담양군'),('46790','전남광주통합특별시','화순군'),('46840','전남광주통합특별시','무안군'),('46880','전남광주통합특별시','장성군');
/*!40000 ALTER TABLE `district` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `employer_survey`
--

DROP TABLE IF EXISTS `employer_survey`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `employer_survey` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `attendance_record_id` bigint NOT NULL,
  `worked_diligently` tinyint(1) DEFAULT NULL COMMENT '성실하게 일 했는지 응답 (NULL = 미응답)',
  `would_rehire` tinyint(1) DEFAULT NULL COMMENT '다시 고용하고 싶은지 응답 (NULL = 미응답)',
  `arrived_on_time` tinyint(1) DEFAULT NULL COMMENT '제시간에 출근 했는지 응답 (NULL = 미응답)',
  `skipped` tinyint(1) NOT NULL DEFAULT '0' COMMENT '스킵 여부',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `attendance_record_id` (`attendance_record_id`),
  CONSTRAINT `fk_employer_survey_attendance_record` FOREIGN KEY (`attendance_record_id`) REFERENCES `attendance_record` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='고용주가 퇴근 후 설문';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `employer_survey`
--

LOCK TABLES `employer_survey` WRITE;
/*!40000 ALTER TABLE `employer_survey` DISABLE KEYS */;
/*!40000 ALTER TABLE `employer_survey` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `flyway_schema_history`
--

DROP TABLE IF EXISTS `flyway_schema_history`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `flyway_schema_history` (
  `installed_rank` int NOT NULL,
  `version` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `description` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL,
  `type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `script` varchar(1000) COLLATE utf8mb4_unicode_ci NOT NULL,
  `checksum` int DEFAULT NULL,
  `installed_by` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `installed_on` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `execution_time` int NOT NULL,
  `success` tinyint(1) NOT NULL,
  PRIMARY KEY (`installed_rank`),
  KEY `flyway_schema_history_s_idx` (`success`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `flyway_schema_history`
--

LOCK TABLES `flyway_schema_history` WRITE;
/*!40000 ALTER TABLE `flyway_schema_history` DISABLE KEYS */;
INSERT INTO `flyway_schema_history` VALUES (1,'1','init schema','SQL','V1__init_schema.sql',-2003061310,'root','2026-07-31 08:41:21',391,1),(2,'2','add member interest district','SQL','V2__add_member_interest_district.sql',-649602952,'root','2026-07-31 08:41:22',93,1),(3,'3','remove member phone column','SQL','V3__remove_member_phone_column.sql',-1063799077,'root','2026-07-31 08:41:22',173,1),(4,'4','create module profile tables','SQL','V4__create_module_profile_tables.sql',1017211676,'root','2026-07-31 08:41:23',790,1),(5,'5','insert work condition and work time','SQL','V5__insert_work_condition_and_work_time.sql',-1500074585,'root','2026-07-31 08:41:23',11,1),(6,'6','create district','SQL','V6__create_district.sql',1257384832,'root','2026-07-31 08:41:23',65,1),(7,'7','attendance tables','SQL','V7__attendance_tables.sql',-1655863599,'root','2026-08-03 01:31:49',282,1),(8,'8','create notification tables','SQL','V8__create_notification_tables.sql',-2005787770,'root','2026-08-03 01:31:49',190,1),(9,'9','create wallet and settlement table','SQL','V9__create_wallet_and_settlement_table.sql',525859758,'root','2026-08-03 01:31:49',193,1),(10,'10','create application','SQL','V10__create_application.sql',-108754125,'root','2026-08-03 01:31:49',118,1),(11,'11','add succession offer to application','SQL','V11__add_succession_offer_to_application.sql',1235210238,'root','2026-08-03 01:31:50',413,1),(12,'12','create trust tables','SQL','V12__create_trust_tables.sql',1472565108,'root','2026-08-03 01:31:50',305,1),(13,'13','create ai job table','SQL','V13__create_ai_job_table.sql',1556946506,'root','2026-08-04 00:24:37',89,1),(14,'14','add datas','SQL','V14__add_datas.sql',1509077988,'root','2026-08-04 00:32:56',77,1),(15,'15','add unfilled warned at to job post','SQL','V15__add_unfilled_warned_at_to_job_post.sql',-2122892683,'root','2026-08-04 00:32:56',151,1),(16,'16','create job post condition tables','SQL','V16__create_job_post_condition_tables.sql',277524907,'root','2026-08-04 04:24:32',263,1),(17,'17','add survey requested at to attendance record','SQL','V17__add_survey_requested_at_to_attendance_record.sql',907029436,'root','2026-08-04 04:24:33',89,1),(18,'18','add dev members','SQL','V18__add_dev_members.sql',617132033,'root','2026-08-05 06:11:35',52,1),(19,'19','add min trust score to job post','SQL','V19__add_min_trust_score_to_job_post.sql',1384821077,'root','2026-08-06 02:23:06',270,1),(20,'20','change default trust score','SQL','V20__change_default_trust_score.sql',-332171308,'root','2026-08-06 07:49:31',69,1);
/*!40000 ALTER TABLE `flyway_schema_history` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_post`
--

DROP TABLE IF EXISTS `job_post`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_post` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `employer_id` bigint NOT NULL COMMENT '작성자(구인자) FK -> member.id, role=EMPLOYER',
  `title` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '공고 제목',
  `description` text COLLATE utf8mb4_unicode_ci COMMENT '추가 설명',
  `work_start_at` datetime NOT NULL COMMENT '근로 시작 일시',
  `work_end_at` datetime NOT NULL COMMENT '근로 종료 일시',
  `pay` int NOT NULL COMMENT '1인이 근로를 모두 마쳤을 때 받는 총액(원)',
  `address_base` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '기본 주소(도로명)',
  `address_detail` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '상세 주소(동·호수·층)',
  `bcode` char(10) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '법정동 코드 10자리 (읍면동 단위 확장 대비 보관, 현재 미사용)',
  `sigungu_code` char(5) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시군구 코드 5자리 (필터용, 주소 API가 별도 제공)',
  `sido` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시도 표시용',
  `sigungu` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시군구 표시용',
  `recruit_count` int NOT NULL COMMENT '총 정원 (변하지 않음)',
  `filled_count` int NOT NULL DEFAULT '0' COMMENT '확정된 인원 수 (남은 자리 = recruit_count - filled_count)',
  `application_deadline` datetime NOT NULL COMMENT '지원 마감 일시',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'OPEN' COMMENT 'OPEN / CLOSED / CANCELED / COMPLETED (취소는 삭제 대신 상태 전환)',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `unfilled_warned_at` datetime(6) DEFAULT NULL,
  `min_trust_score` int DEFAULT NULL COMMENT '신청 가능한 최소 신뢰 점수 (0-100). NULL이면 제한 없음',
  PRIMARY KEY (`id`),
  KEY `fk_job_post_employer` (`employer_id`),
  CONSTRAINT `fk_job_post_employer` FOREIGN KEY (`employer_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_job_post_deadline` CHECK ((`application_deadline` <= `work_start_at`)),
  CONSTRAINT `ck_job_post_filled_count` CHECK (((`filled_count` >= 0) and (`filled_count` <= `recruit_count`))),
  CONSTRAINT `ck_job_post_min_trust_score` CHECK (((`min_trust_score` is null) or (`min_trust_score` between 0 and 100))),
  CONSTRAINT `ck_job_post_pay` CHECK ((`pay` >= 0)),
  CONSTRAINT `ck_job_post_recruit_count` CHECK ((`recruit_count` >= 1)),
  CONSTRAINT `ck_job_post_status` CHECK ((`status` in (_utf8mb4'OPEN',_utf8mb4'CLOSED',_utf8mb4'CANCELED',_utf8mb4'COMPLETED'))),
  CONSTRAINT `ck_job_post_work_period` CHECK ((`work_end_at` > `work_start_at`))
) ENGINE=InnoDB AUTO_INCREMENT=39 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공고';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post`
--

LOCK TABLES `job_post` WRITE;
/*!40000 ALTER TABLE `job_post` DISABLE KEYS */;
INSERT INTO `job_post` VALUES (8,2,'편의점','테스트','2026-08-07 09:00:00','2026-08-07 13:00:00',12000,'전남광주통합특별시 광산구 장신로 306 (신창동, 신창동 대광로제비앙아파트)',NULL,'2920011800','29200','전남광주통합특별시','광산구',2,1,'2026-08-06 01:49:00','CLOSED','2026-08-04 10:50:30','2026-08-06 11:13:07',NULL,NULL),(9,2,'테스트','ㅇ','2026-08-04 11:44:00','2026-08-04 15:44:00',10000,'전남광주통합특별시 남구 봉선로 1 (봉선동)',NULL,'2915510600','29155','전남광주통합특별시','남구',3,1,'2026-08-04 11:35:00','CLOSED','2026-08-04 11:28:35','2026-08-04 11:35:04','2026-08-04 11:29:04.476122',NULL);
/*!40000 ALTER TABLE `job_post` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_post_certification`
--

DROP TABLE IF EXISTS `job_post_certification`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_post_certification` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `job_post_id` bigint NOT NULL,
  `certification_id` bigint NOT NULL,
  `requirement_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_job_post_certification` (`job_post_id`,`certification_id`),
  KEY `idx_job_post_certification_certification` (`certification_id`),
  CONSTRAINT `fk_job_post_certification_certification` FOREIGN KEY (`certification_id`) REFERENCES `certification` (`id`),
  CONSTRAINT `fk_job_post_certification_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `ck_job_post_certification_requirement_type` CHECK ((`requirement_type` in (_utf8mb4'REQUIRED',_utf8mb4'PREFERRED')))
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공고-자격증 중간 테이블';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post_certification`
--

LOCK TABLES `job_post_certification` WRITE;
/*!40000 ALTER TABLE `job_post_certification` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_post_certification` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `job_post_work_condition`
--

DROP TABLE IF EXISTS `job_post_work_condition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `job_post_work_condition` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `job_post_id` bigint NOT NULL,
  `work_condition_id` bigint NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_job_post_work_condition` (`job_post_id`,`work_condition_id`),
  KEY `idx_job_post_work_condition_condition` (`work_condition_id`),
  CONSTRAINT `fk_job_post_work_condition_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `fk_job_post_work_condition_work_condition` FOREIGN KEY (`work_condition_id`) REFERENCES `work_condition` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='공고-근무 조건 중간 테이블';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `job_post_work_condition`
--

LOCK TABLES `job_post_work_condition` WRITE;
/*!40000 ALTER TABLE `job_post_work_condition` DISABLE KEYS */;
/*!40000 ALTER TABLE `job_post_work_condition` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `member`
--

DROP TABLE IF EXISTS `member`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `member` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `role` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'WORKER 또는 EMPLOYER',
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '이름',
  `status` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ACTIVE' COMMENT 'ACTIVE 또는 SUSPENDED',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  CONSTRAINT `ck_member_role` CHECK ((`role` in (_utf8mb4'WORKER',_utf8mb4'EMPLOYER'))),
  CONSTRAINT `ck_member_status` CHECK ((`status` in (_utf8mb4'ACTIVE',_utf8mb4'SUSPENDED')))
) ENGINE=InnoDB AUTO_INCREMENT=110 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='회원';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `member`
--

LOCK TABLES `member` WRITE;
/*!40000 ALTER TABLE `member` DISABLE KEYS */;
INSERT INTO `member` VALUES (2,'EMPLOYER','왱근','ACTIVE','2026-08-03 06:38:05','2026-08-03 06:38:05'),(100,'WORKER','개발용구직자','ACTIVE','2026-08-05 15:11:35','2026-08-05 15:11:35'),(101,'EMPLOYER','개발용구인자','ACTIVE','2026-08-05 15:11:35','2026-08-05 15:11:35'),(102,'WORKER','장원근','ACTIVE','2026-08-05 08:04:03','2026-08-05 08:04:03');
/*!40000 ALTER TABLE `member` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `member_device_token`
--

DROP TABLE IF EXISTS `member_device_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `member_device_token` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `token` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  `updated_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_device_token_token` (`token`),
  KEY `idx_member_device_token_member` (`member_id`),
  CONSTRAINT `fk_member_device_token_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `member_device_token`
--

LOCK TABLES `member_device_token` WRITE;
/*!40000 ALTER TABLE `member_device_token` DISABLE KEYS */;
/*!40000 ALTER TABLE `member_device_token` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `member_interest_district`
--

DROP TABLE IF EXISTS `member_interest_district`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `member_interest_district` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL COMMENT 'FK -> member.id, 관심 구역을 등록한 근로자',
  `sigungu_code` char(5) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시군구 코드 5자리 (job_post.sigungu_code와 값으로 매칭)',
  `sido` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시도 표시용',
  `sigungu` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '시군구 표시용',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_interest_district_member_sigungu` (`member_id`,`sigungu_code`),
  CONSTRAINT `fk_member_interest_district_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='회원 관심 행정구역';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `member_interest_district`
--

LOCK TABLES `member_interest_district` WRITE;
/*!40000 ALTER TABLE `member_interest_district` DISABLE KEYS */;
INSERT INTO `member_interest_district` VALUES (6,102,'29110','전남광주통합특별시','동구','2026-08-05 17:04:11'),(7,102,'29140','전남광주통합특별시','서구','2026-08-05 17:04:11'),(8,102,'29155','전남광주통합특별시','남구','2026-08-05 17:04:11'),(9,102,'29170','전남광주통합특별시','북구','2026-08-05 17:04:11'),(10,102,'29200','전남광주통합특별시','광산구','2026-08-05 17:04:11');
/*!40000 ALTER TABLE `member_interest_district` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `member_notification`
--

DROP TABLE IF EXISTS `member_notification`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `member_notification` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `job_post_id` bigint DEFAULT NULL,
  `type` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `title` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `body` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expires_at` datetime(6) DEFAULT NULL,
  `read_at` datetime(6) DEFAULT NULL,
  `created_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  `updated_at` datetime(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
  PRIMARY KEY (`id`),
  KEY `fk_member_notification_job_post` (`job_post_id`),
  KEY `idx_member_notification_member_created` (`member_id`,`created_at`),
  KEY `idx_member_notification_member_read` (`member_id`,`read_at`),
  CONSTRAINT `fk_member_notification_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_member_notification_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `member_notification`
--

LOCK TABLES `member_notification` WRITE;
/*!40000 ALTER TABLE `member_notification` DISABLE KEYS */;
INSERT INTO `member_notification` VALUES (7,2,9,'UNFILLED_WARNING','아직 인원이 부족해요','‘테스트’ 공고의 모집 인원을 확인해 주세요.',NULL,NULL,'2026-08-04 02:29:04.526314','2026-08-04 02:29:04.526314');
/*!40000 ALTER TABLE `member_notification` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `member_refresh_token`
--

DROP TABLE IF EXISTS `member_refresh_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `member_refresh_token` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL COMMENT 'FK -> member.id',
  `token_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '해싱된 리프레시 토큰',
  `issued_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `expires_at` datetime NOT NULL,
  `revoked_at` datetime DEFAULT NULL COMMENT '기본 NULL, 토큰 파기 시 파기 일시',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member_refresh_token_hash` (`token_hash`),
  KEY `idx_member_refresh_token_member` (`member_id`,`expires_at`),
  CONSTRAINT `fk_member_refresh_token_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='리프레시 토큰';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `member_refresh_token`
--

LOCK TABLES `member_refresh_token` WRITE;
/*!40000 ALTER TABLE `member_refresh_token` DISABLE KEYS */;
INSERT INTO `member_refresh_token` VALUES (2,2,'eGQr96KkFbUOv0bqdLFC/6DtqGUzUDBSlT1Fmz/oSkY=','2026-08-03 06:38:05','2027-01-30 06:38:05','2026-08-03 06:44:25'),(7,2,'X113ScUbRzlHItKVZCdr7pMcyVgRw9ePYZqiLYWlyA4=','2026-08-03 06:45:06','2027-01-30 06:45:06','2026-08-03 06:47:51'),(8,2,'fF4Rxofj7yd/glc0Ww5Te+yd3Swq+FlS7MI4uGwI6Bs=','2026-08-03 06:47:56','2027-01-30 06:47:56','2026-08-03 06:47:57'),(11,2,'GUQs0CUgmNM7xYBJhdW4cGQVg/QH7KT8saWM1r/hxaw=','2026-08-04 01:02:33','2027-01-31 01:02:33','2026-08-04 01:03:30'),(13,2,'h+tDvsrN83rFHzPJIPR+0jux3PI7cA1jKd0wjyletDA=','2026-08-04 01:22:35','2027-01-31 01:22:35','2026-08-04 02:02:26'),(15,2,'39tMQ8N2VNjESy29PiVX+gqSpLq6C/WdiMp+7RcZMj4=','2026-08-04 02:04:16','2027-01-31 02:04:16','2026-08-04 02:04:37'),(17,2,'Ca31lHu6JUQWaTpTTvJXxg+6l1knhDSPdvC20UdyrU0=','2026-08-04 02:05:11','2027-01-31 02:05:11','2026-08-04 02:06:14'),(19,2,'ukg0BLy4ybHbF8YeF8efvmHyYiprBKJtGK+o6/5XhY8=','2026-08-04 02:12:20','2027-01-31 02:12:20','2026-08-04 02:12:37'),(21,2,'5keMC5OHHVE8a2GsZEY69tmn79+GRqZG6SA0TaseZnk=','2026-08-04 02:18:26','2027-01-31 02:18:26','2026-08-04 02:19:08'),(22,2,'Wgp8iHR8s651k43VbRdvRYWISyA84MXHim713Uyusug=','2026-08-04 02:19:14','2027-01-31 02:19:14','2026-08-04 02:19:18'),(25,2,'lH11jr0/mvDOz2nGadjNtT4XuJBUUg1UVYDyH9ckosY=','2026-08-04 02:21:05','2027-01-31 02:21:05','2026-08-04 02:21:11'),(27,2,'ASMIF98C+C+8DqWQDYghHPan8qOMbGUh45odXBv3Bmw=','2026-08-04 02:27:25','2027-01-31 02:27:25','2026-08-04 02:28:37'),(29,2,'Odwkz80GO7vpwV47qP5ApZc5uKcQqM245ycE/3UR2WU=','2026-08-04 02:29:14','2027-01-31 02:29:14','2026-08-04 02:30:06'),(31,2,'h9Cf1T5nXYFl3J3KqsS7n4obKfSvcW5SpBnDddDYUBI=','2026-08-04 03:00:27','2027-01-31 03:00:27','2026-08-04 04:26:31'),(40,2,'ASQaE6y1m/b2Gjhgm0sqF7KkRQQQ4mkSFbL0EDjTjQA=','2026-08-05 07:38:44','2027-02-01 07:38:44','2026-08-05 07:38:46'),(41,2,'CuJ8GOIKpUKq5+MA4wg3crVs6R5Sj6hWdM5fRtHJIwk=','2026-08-05 08:03:45','2027-02-01 08:03:45','2026-08-05 08:03:50'),(42,102,'dnaxEhVjxNqimzOxmgAFcZdJ2sW1oQ843UBwWXNCZwE=','2026-08-05 08:04:03','2027-02-01 08:04:03','2026-08-05 08:15:09'),(43,2,'ks+7dTC/nUUhb/Lu3wNRWm03BWl6vJVbZiRfJYAMwrM=','2026-08-05 08:18:39','2027-02-01 08:18:39','2026-08-05 08:18:42'),(44,102,'sietSgi/QatgkM2Fns+Ai0BTFnGQscE4C1+VBecw2JU=','2026-08-05 08:18:47','2027-02-01 08:18:47','2026-08-07 02:15:47'),(45,100,'q+742YUvEGFUvboqhNML+XwTmUDVpWjy3cQxZamp7D0=','2026-08-07 00:04:08','2027-02-03 00:04:08','2026-08-07 02:15:15'),(46,101,'Ua94FGvOtQsi0rCZI7d0uYLdOabNsmM8VK3ABsVtRTQ=','2026-08-07 01:32:01','2027-02-03 01:32:01','2026-08-07 02:15:10'),(47,101,'2AEp2jLxSWHOJ+budrxnK7YBUlHq0DGbmdosyn5NQrc=','2026-08-07 01:56:29','2027-02-03 01:56:29','2026-08-07 01:56:57'),(48,101,'j+tq3VEjQaPdj2U4i+ASIo2od3C5j0u9gt+aQImgbCQ=','2026-08-07 01:56:57','2027-02-03 01:56:57','2026-08-07 01:57:32'),(49,101,'jUlhf6dfPEfLpM8th6h3LuYUbdZialtNB640pbh6B/0=','2026-08-07 01:57:32','2027-02-03 01:57:32',NULL),(50,100,'5s4DP5ftwiMaZ6ATJX6zk7o9qa9jQBzwGTsf1sLGcBA=','2026-08-07 02:15:15','2027-02-03 02:15:15','2026-08-07 02:15:21'),(51,2,'pMmqhLsufz21RE62X/hT6U0XPqdcxbM0eR4wq7S31p8=','2026-08-07 02:15:41','2027-02-03 02:15:41','2026-08-07 02:15:43'),(52,102,'Zi5WOXjRJf3avd3hSrH0Cx54HIZyyjbxqcYSXA7WDK4=','2026-08-07 02:15:47','2027-02-03 02:15:47','2026-08-07 03:04:25'),(53,100,'6jVZ1iM6ToZ5VG08o2FaB/VkvX5AS8yUu8i0EtVYcis=','2026-08-07 02:57:12','2027-02-03 02:57:12','2026-08-07 03:04:52'),(54,100,'BWiqTBV7ifVs+MUg9HiFRY8HDs9YNJ+vHATwAEPodKw=','2026-08-07 03:04:52','2027-02-03 03:04:52',NULL);
/*!40000 ALTER TABLE `member_refresh_token` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_account`
--

DROP TABLE IF EXISTS `oauth_account`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_account` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL COMMENT 'FK -> member.id',
  `provider` varchar(15) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'KAKAO 또는 NAVER',
  `provider_user_id` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Provider의 사용자 식별 아이디',
  `email` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `connected_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_account_provider_user` (`provider`,`provider_user_id`),
  KEY `idx_oauth_account_member` (`member_id`),
  CONSTRAINT `fk_oauth_account_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_oauth_account_provider` CHECK ((`provider` in (_utf8mb4'KAKAO',_utf8mb4'NAVER')))
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='소셜 로그인 계정';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_account`
--

LOCK TABLES `oauth_account` WRITE;
/*!40000 ALTER TABLE `oauth_account` DISABLE KEYS */;
INSERT INTO `oauth_account` VALUES (2,2,'KAKAO','5012721538','princejwg@naver.com','2026-08-03 06:38:05'),(7,100,'KAKAO','dev-worker-100','dev.worker@example.com','2026-08-05 15:11:35'),(8,101,'KAKAO','dev-employer-101','dev.employer@example.com','2026-08-05 15:11:35'),(9,102,'NAVER','r3MTHgmnh2g9D6DRutNwFHAw7WMy105BoETiGrlWyVk','princejwg@naver.com','2026-08-05 08:04:03');
/*!40000 ALTER TABLE `oauth_account` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `prefer_work_condition`
--

DROP TABLE IF EXISTS `prefer_work_condition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prefer_work_condition` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `work_condition_id` bigint NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_prefer_work_condition` (`member_id`,`work_condition_id`),
  KEY `fk_prefer_work_condition_work_condition` (`work_condition_id`),
  CONSTRAINT `fk_prefer_work_condition_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`),
  CONSTRAINT `fk_prefer_work_condition_work_condition` FOREIGN KEY (`work_condition_id`) REFERENCES `work_condition` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='멤버와 근무 조건 중간 테이블';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `prefer_work_condition`
--

LOCK TABLES `prefer_work_condition` WRITE;
/*!40000 ALTER TABLE `prefer_work_condition` DISABLE KEYS */;
/*!40000 ALTER TABLE `prefer_work_condition` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `prefer_work_time`
--

DROP TABLE IF EXISTS `prefer_work_time`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `prefer_work_time` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `work_time_id` bigint NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_prefer_work_time` (`member_id`,`work_time_id`),
  KEY `fk_prefer_work_time_work_time` (`work_time_id`),
  CONSTRAINT `fk_prefer_work_time_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`),
  CONSTRAINT `fk_prefer_work_time_work_time` FOREIGN KEY (`work_time_id`) REFERENCES `work_time` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='멤버와 업무 시간대 중간 테이블';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `prefer_work_time`
--

LOCK TABLES `prefer_work_time` WRITE;
/*!40000 ALTER TABLE `prefer_work_time` DISABLE KEYS */;
/*!40000 ALTER TABLE `prefer_work_time` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `profile_certification`
--

DROP TABLE IF EXISTS `profile_certification`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `profile_certification` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `certification_id` bigint NOT NULL,
  `verify_status` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING' COMMENT '진위 검증 상태',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_profile_certification` (`member_id`,`certification_id`),
  KEY `fk_profile_certification_certification` (`certification_id`),
  CONSTRAINT `fk_profile_certification_certification` FOREIGN KEY (`certification_id`) REFERENCES `certification` (`id`),
  CONSTRAINT `fk_profile_certification_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_verify_status` CHECK ((`verify_status` in (_utf8mb4'PENDING',_utf8mb4'VERIFIED',_utf8mb4'REJECTED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='멤버-자격증 중간 테이블';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `profile_certification`
--

LOCK TABLES `profile_certification` WRITE;
/*!40000 ALTER TABLE `profile_certification` DISABLE KEYS */;
/*!40000 ALTER TABLE `profile_certification` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `profile_experience`
--

DROP TABLE IF EXISTS `profile_experience`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `profile_experience` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `details` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '업무 내용',
  `work_month` int NOT NULL COMMENT '업무 월수',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `fk_profile_experience_member` (`member_id`),
  CONSTRAINT `fk_profile_experience_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='업무 경력';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `profile_experience`
--

LOCK TABLES `profile_experience` WRITE;
/*!40000 ALTER TABLE `profile_experience` DISABLE KEYS */;
/*!40000 ALTER TABLE `profile_experience` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `profile_introduction`
--

DROP TABLE IF EXISTS `profile_introduction`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `profile_introduction` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `member_id` bigint NOT NULL,
  `introduction` text COLLATE utf8mb4_unicode_ci,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `member_id` (`member_id`),
  CONSTRAINT `fk_profile_introduction_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='자기소개';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `profile_introduction`
--

LOCK TABLES `profile_introduction` WRITE;
/*!40000 ALTER TABLE `profile_introduction` DISABLE KEYS */;
/*!40000 ALTER TABLE `profile_introduction` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `settlement`
--

DROP TABLE IF EXISTS `settlement`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `settlement` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `attendance_record_id` bigint NOT NULL,
  `worker_id` bigint NOT NULL,
  `job_post_id` bigint NOT NULL,
  `amount` bigint NOT NULL,
  `settled_at` datetime NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `attendance_record_id` (`attendance_record_id`),
  KEY `fk_settlement_member` (`worker_id`),
  KEY `fk_settlement_job_post` (`job_post_id`),
  CONSTRAINT `fk_settlement_attendance_record` FOREIGN KEY (`attendance_record_id`) REFERENCES `attendance_record` (`id`),
  CONSTRAINT `fk_settlement_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `fk_settlement_member` FOREIGN KEY (`worker_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_settlement_amount` CHECK ((`amount` >= 0))
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='정산 내역';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `settlement`
--

LOCK TABLES `settlement` WRITE;
/*!40000 ALTER TABLE `settlement` DISABLE KEYS */;
/*!40000 ALTER TABLE `settlement` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trust_penalty_event`
--

DROP TABLE IF EXISTS `trust_penalty_event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `trust_penalty_event` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `worker_id` bigint NOT NULL,
  `job_post_id` bigint NOT NULL,
  `event_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '(NO_SHOW, LATE_CANCEL)',
  `points` int NOT NULL COMMENT '감소 폭 (양수)',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_trust_penalty_event` (`worker_id`,`job_post_id`,`event_type`),
  KEY `fk_trust_penalty_event_job_post` (`job_post_id`),
  CONSTRAINT `fk_trust_penalty_event_job_post` FOREIGN KEY (`job_post_id`) REFERENCES `job_post` (`id`),
  CONSTRAINT `fk_trust_penalty_event_member` FOREIGN KEY (`worker_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_trust_penalty_event_points` CHECK ((`points` >= 0)),
  CONSTRAINT `ck_trust_penalty_event_type` CHECK ((`event_type` in (_utf8mb4'NO_SHOW',_utf8mb4'LATE_CANCEL')))
) ENGINE=InnoDB AUTO_INCREMENT=227 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='신뢰 감소 이벤트';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trust_penalty_event`
--

LOCK TABLES `trust_penalty_event` WRITE;
/*!40000 ALTER TABLE `trust_penalty_event` DISABLE KEYS */;
/*!40000 ALTER TABLE `trust_penalty_event` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `trust_score`
--

DROP TABLE IF EXISTS `trust_score`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `trust_score` (
  `worker_id` bigint NOT NULL,
  `score` int NOT NULL DEFAULT '100' COMMENT '신뢰 점수 (0-100)',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`worker_id`),
  CONSTRAINT `fk_trust_score_member` FOREIGN KEY (`worker_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_trust_score_range` CHECK ((`score` between 0 and 100))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='근로자 신뢰 점수';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `trust_score`
--

LOCK TABLES `trust_score` WRITE;
/*!40000 ALTER TABLE `trust_score` DISABLE KEYS */;
INSERT INTO `trust_score` VALUES (100,100,'2026-08-05 15:11:35','2026-08-06 16:49:31'),(102,100,'2026-08-05 08:04:03','2026-08-06 16:49:31');
/*!40000 ALTER TABLE `trust_score` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `wallet`
--

DROP TABLE IF EXISTS `wallet`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `wallet` (
  `member_id` bigint NOT NULL,
  `balance` bigint NOT NULL DEFAULT '0',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`member_id`),
  CONSTRAINT `fk_wallet_member` FOREIGN KEY (`member_id`) REFERENCES `member` (`id`),
  CONSTRAINT `ck_wallet_balance` CHECK ((`balance` >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='근로자 포인트 지갑';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `wallet`
--

LOCK TABLES `wallet` WRITE;
/*!40000 ALTER TABLE `wallet` DISABLE KEYS */;
INSERT INTO `wallet` VALUES (100,0,'2026-08-05 15:11:35','2026-08-05 15:11:35'),(102,0,'2026-08-05 08:04:03','2026-08-05 08:04:03');
/*!40000 ALTER TABLE `wallet` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `work_condition`
--

DROP TABLE IF EXISTS `work_condition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `work_condition` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `code` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '근무 조건 코드',
  `details` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='근무 조건 (서서 하는 일, 무거운 짐 나르기, 손님 응대 등)';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `work_condition`
--

LOCK TABLES `work_condition` WRITE;
/*!40000 ALTER TABLE `work_condition` DISABLE KEYS */;
INSERT INTO `work_condition` VALUES (1,'STANDING','서서 하는 일'),(2,'HEAVY_LIFTING','무거운 짐 나르기'),(3,'CUSTOMER_SERVICE','손님 응대'),(4,'CLEANING','청소 및 정리 업무'),(5,'OUTDOOR','야외 근무'),(6,'DRIVING','운전 필요');
/*!40000 ALTER TABLE `work_condition` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `work_time`
--

DROP TABLE IF EXISTS `work_time`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `work_time` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `code` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '업무 시간 코드',
  `details` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `sort_order` int NOT NULL DEFAULT '0' COMMENT '정렬 순서 맞추기 위한 컬럼',
  `day_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '요일 구분 (평일/토요일/일요일)',
  `start_time` time NOT NULL COMMENT '시간대의 시작 시간(하루 전체면 00:00)',
  `end_time` time NOT NULL COMMENT '시간대의 끝 시간(하루 전체면 23:59:59). 엔티티가 LocalTime이라 24:00은 쓸 수 없다',
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`),
  CONSTRAINT `ck_day_type` CHECK ((`day_type` in (_utf8mb4'WEEKDAY',_utf8mb4'SATURDAY',_utf8mb4'SUNDAY'))),
  CONSTRAINT `ck_work_time_end_range` CHECK (((`end_time` >= _utf8mb4'00:00:00') and (`end_time` < _utf8mb4'24:00:00'))),
  CONSTRAINT `ck_work_time_start_range` CHECK (((`start_time` >= _utf8mb4'00:00:00') and (`start_time` < _utf8mb4'24:00:00')))
) ENGINE=InnoDB AUTO_INCREMENT=25 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='업무 시간대 (평일 오전, 토요일 오전, 일요일 등)';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `work_time`
--

LOCK TABLES `work_time` WRITE;
/*!40000 ALTER TABLE `work_time` DISABLE KEYS */;
INSERT INTO `work_time` VALUES (13,'WEEKDAY_DAWN','평일 심야',1,'WEEKDAY','00:00:00','06:00:00'),(14,'WEEKDAY_MORNING','평일 오전',2,'WEEKDAY','06:00:00','12:00:00'),(15,'WEEKDAY_AFTERNOON','평일 오후',3,'WEEKDAY','12:00:00','18:00:00'),(16,'WEEKDAY_EVENING','평일 저녁',4,'WEEKDAY','18:00:00','23:59:59'),(17,'SATURDAY_DAWN','토요일 심야',5,'SATURDAY','00:00:00','06:00:00'),(18,'SATURDAY_MORNING','토요일 오전',6,'SATURDAY','06:00:00','12:00:00'),(19,'SATURDAY_AFTERNOON','토요일 오후',7,'SATURDAY','12:00:00','18:00:00'),(20,'SATURDAY_EVENING','토요일 저녁',8,'SATURDAY','18:00:00','23:59:59'),(21,'SUNDAY_DAWN','일요일 심야',9,'SUNDAY','00:00:00','06:00:00'),(22,'SUNDAY_MORNING','일요일 오전',10,'SUNDAY','06:00:00','12:00:00'),(23,'SUNDAY_AFTERNOON','일요일 오후',11,'SUNDAY','12:00:00','18:00:00'),(24,'SUNDAY_EVENING','일요일 저녁',12,'SUNDAY','18:00:00','23:59:59');
/*!40000 ALTER TABLE `work_time` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `worker_survey`
--

DROP TABLE IF EXISTS `worker_survey`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `worker_survey` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `attendance_record_id` bigint NOT NULL,
  `job_matched_posting` tinyint(1) DEFAULT NULL COMMENT '공고과 맞는 작업 응답 (NULL = 미응답)',
  `finished_on_time` tinyint(1) DEFAULT NULL COMMENT '종료 시간에 맞춰 퇴근 여부 응답 (NULL = 미응답)',
  `was_friendly` tinyint(1) DEFAULT NULL COMMENT '친절했는지 응답 (NULL = 미응답)',
  `skipped` tinyint(1) NOT NULL DEFAULT '0' COMMENT '스킵 여부',
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `attendance_record_id` (`attendance_record_id`),
  CONSTRAINT `fk_worker_survey_attendance_record` FOREIGN KEY (`attendance_record_id`) REFERENCES `attendance_record` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='근로자가 퇴근 후 설문';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `worker_survey`
--

LOCK TABLES `worker_survey` WRITE;
/*!40000 ALTER TABLE `worker_survey` DISABLE KEYS */;
/*!40000 ALTER TABLE `worker_survey` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Dumping routines for database 'jobup'
--
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-08-07 13:45:52
