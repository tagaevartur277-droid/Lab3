-- №3. Одно окно Query Tool. Запустить весь файл или по блокам до конца.
-- 0. Исходная связь.
SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint
WHERE conrelid='mail'::regclass AND contype='f';

-- 1. Временное нарушение, изменения другим сеансам не видны.
BEGIN;
ALTER TABLE mail DROP CONSTRAINT fk_office;
INSERT INTO mail VALUES (999,'TEST999','2026-10-12 19:00',100,120,true,NULL);

-- 2. Все отделения, включая те, где не было приёма.
SELECT o.office_id, o.city, o.address, m.track, m.received_at,
       m.declared_value, m.cost, m.paid, m.sent_at
FROM offices o LEFT JOIN mail m ON o.office_id=m.office_id
ORDER BY o.office_id,m.track;

-- 3. Все отправления, включая принятое отсутствующим отделением.
SELECT o.office_id, o.city, o.address, m.*
FROM offices o RIGHT JOIN mail m ON o.office_id=m.office_id
ORDER BY m.office_id,m.track;

-- 4. Оба вида несовпадений.
SELECT o.office_id AS existing_id, o.city, m.*
FROM offices o FULL JOIN mail m ON o.office_id=m.office_id
ORDER BY COALESCE(o.office_id,m.office_id),m.track;

-- 5. Только нарушение внешнего ключа.
SELECT m.*, o.city FROM mail m LEFT JOIN offices o ON o.office_id=m.office_id
WHERE o.office_id IS NULL;

-- 6. Откат одновременно возвращает ключ и убирает тестовую запись.
ROLLBACK;
SELECT conname, convalidated, pg_get_constraintdef(oid) AS definition,
 (SELECT count(*) FROM mail m LEFT JOIN offices o USING(office_id)
  WHERE o.office_id IS NULL) AS violations
FROM pg_constraint WHERE conrelid='mail'::regclass AND conname='fk_office';
