-- Ensure root user can connect from any host with the correct password
-- This script runs only on first initialization when the data directory is empty
SET PASSWORD FOR 'root'@'%' = 'admin';
FLUSH PRIVILEGES;

