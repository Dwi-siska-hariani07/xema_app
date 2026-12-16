/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;

/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;

/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;

/*!40101 SET NAMES utf8mb4 */;

/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;

/*!40103 SET TIME_ZONE='+00:00' */;

/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;

/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;

/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;

/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `failed_jobs` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `uuid` varchar(255) NOT NULL,

  `connection` text NOT NULL,

  `queue` text NOT NULL,

  `payload` longtext NOT NULL,

  `exception` longtext NOT NULL,

  `failed_at` timestamp NOT NULL DEFAULT current_timestamp(),

  PRIMARY KEY (`id`),

  UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `migrations` (

  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,

  `migration` varchar(255) NOT NULL,

  `batch` int(11) NOT NULL,

  PRIMARY KEY (`id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `password_reset_tokens` (

  `email` varchar(255) NOT NULL,

  `token` varchar(255) NOT NULL,

  `created_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`email`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `personal_access_tokens` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `tokenable_type` varchar(255) NOT NULL,

  `tokenable_id` bigint(20) unsigned NOT NULL,

  `name` varchar(255) NOT NULL,

  `token` varchar(64) NOT NULL,

  `abilities` text DEFAULT NULL,

  `last_used_at` timestamp NULL DEFAULT NULL,

  `expires_at` timestamp NULL DEFAULT NULL,

  `created_at` timestamp NULL DEFAULT NULL,

  `updated_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`id`),

  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),

  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `push_notifications` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `user_id` bigint(20) unsigned DEFAULT NULL,

  `title` varchar(255) NOT NULL,

  `body` text NOT NULL,

  `type` varchar(30) NOT NULL DEFAULT 'system',

  `is_read` tinyint(1) NOT NULL DEFAULT 0,

  `fcm_status` varchar(30) NOT NULL DEFAULT 'simulated',

  `created_at` timestamp NULL DEFAULT NULL,

  `updated_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`id`),

  KEY `push_notifications_user_id_foreign` (`user_id`),

  CONSTRAINT `push_notifications_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `shipments` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `user_id` bigint(20) unsigned NOT NULL,

  `tracking_number` varchar(50) NOT NULL,

  `item_name` varchar(255) NOT NULL DEFAULT 'Kartu Fisik Xema Member',

  `courier` varchar(30) NOT NULL,

  `service` varchar(40) NOT NULL,

  `origin_city` varchar(80) NOT NULL DEFAULT 'Jakarta Pusat',

  `destination_city` varchar(80) NOT NULL,

  `destination_address` text NOT NULL,

  `latitude` decimal(10,7) DEFAULT NULL,

  `longitude` decimal(10,7) DEFAULT NULL,

  `weight_gram` int(10) unsigned NOT NULL DEFAULT 200,

  `shipping_cost` bigint(20) unsigned NOT NULL DEFAULT 15000,

  `etd` varchar(30) DEFAULT NULL,

  `status` varchar(30) NOT NULL DEFAULT 'processing',

  `created_at` timestamp NULL DEFAULT NULL,

  `updated_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`id`),

  UNIQUE KEY `shipments_tracking_number_unique` (`tracking_number`),

  KEY `shipments_user_id_foreign` (`user_id`),

  CONSTRAINT `shipments_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `transactions` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `user_id` bigint(20) unsigned NOT NULL,

  `reference_no` varchar(40) NOT NULL,

  `type` varchar(30) NOT NULL,

  `title` varchar(255) NOT NULL,

  `target_number` varchar(60) DEFAULT NULL,

  `provider` varchar(60) DEFAULT NULL,

  `payment_method` varchar(60) NOT NULL DEFAULT 'Saldo Xema Wallet',

  `amount` bigint(20) unsigned NOT NULL,

  `admin_fee` bigint(20) unsigned NOT NULL DEFAULT 0,

  `total_amount` bigint(20) unsigned NOT NULL,

  `status` varchar(20) NOT NULL DEFAULT 'success',

  `payment_gateway_url` varchar(255) DEFAULT NULL,

  `metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`metadata`)),

  `created_at` timestamp NULL DEFAULT NULL,

  `updated_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`id`),

  UNIQUE KEY `transactions_reference_no_unique` (`reference_no`),

  KEY `transactions_user_id_foreign` (`user_id`),

  CONSTRAINT `transactions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `users` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `name` varchar(255) NOT NULL DEFAULT 'Pengguna Xema',

  `phone` varchar(20) DEFAULT NULL,

  `email` varchar(255) NOT NULL,

  `birth_date` date DEFAULT NULL,

  `pin_hash` varchar(255) DEFAULT NULL,

  `firebase_uid` varchar(255) DEFAULT NULL,

  `auth_provider` varchar(30) NOT NULL DEFAULT 'email',

  `fcm_token` text DEFAULT NULL,

  `role` varchar(20) NOT NULL DEFAULT 'user',

  `avatar_url` varchar(255) DEFAULT NULL,

  `address` text DEFAULT NULL,

  `latitude` decimal(10,7) DEFAULT NULL,

  `longitude` decimal(10,7) DEFAULT NULL,

  `email_verified_at` timestamp NULL DEFAULT NULL,

  `password` varchar(255) DEFAULT NULL,

  `remember_token` varchar(100) DEFAULT NULL,

  `created_at` timestamp NULL DEFAULT NULL,

  `updated_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`id`),

  UNIQUE KEY `users_email_unique` (`email`),

  UNIQUE KEY `users_phone_unique` (`phone`),

  KEY `users_firebase_uid_index` (`firebase_uid`)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40101 SET @saved_cs_client     = @@character_set_client */;

/*!40101 SET character_set_client = utf8 */;

CREATE TABLE `wallets` (

  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,

  `user_id` bigint(20) unsigned NOT NULL,

  `balance` bigint(20) unsigned NOT NULL DEFAULT 1500000,

  `xema_points` int(10) unsigned NOT NULL DEFAULT 2500,

  `gold_grams` decimal(10,4) NOT NULL DEFAULT 5.2400,

  `created_at` timestamp NULL DEFAULT NULL,

  `updated_at` timestamp NULL DEFAULT NULL,

  PRIMARY KEY (`id`),

  UNIQUE KEY `wallets_user_id_unique` (`user_id`),

  CONSTRAINT `wallets_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

/*!40101 SET character_set_client = @saved_cs_client */;

/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;



/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;

/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;

/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;

/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;

/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;
