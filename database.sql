Create table klienti(
  emri varchar2(25),
  mbiemri varchar2(25),
  nr_kontakti number(10),
  eMail varchar2(25),
  adresa varchar2(25),
  klient_id varchar2(25) primary key,
  karta_id INT,
  id_punonjesit number(5),
  targa Varchar2(10),
  FOREIGN KEY (id_punonjesit) REFERENCES punonjes_parkimi(id_punonjesit));


Create table pika_parkimi(
nr_pozicionit number(5) PRIMARY KEY,
zona varchar2(5),
kati number(2),
id_punonjesit number(5),
FOREIGN KEY (id_punonjesit) REFERENCES punonjes_parkimi(id_punonjesit));


Create table punonjes_parkimi(
emri_punonjesit varchar2(25),
mbiemri_punonjesit varchar2(25),
id_punonjesit number (5) PRIMARY KEY,
arka_punonjesit varchar2(20));


Create table mjete_te_regjistruara(
  klient_id varchar2(25),
  targa varchar2(10) PRIMARY KEY,
  FOREIGN KEY (klient_id) REFERENCES klienti(klient_id));

  
Create table karte_anetaresie (
    karta_id INT PRIMARY KEY,
    klient_id varchar2(25),
    data_aktivizimit DATE,
    data_skadimit DATE,
    FOREIGN KEY (klient_id) REFERENCES klienti(klient_id));

    
Create table grup_klientesh (
    grup_id INT PRIMARY KEY, 
    klient_id VARCHAR2(25),   
    zbritje_perqindje DECIMAL(5, 2), 
    ka_zbritje CHAR(1) CHECK (ka_zbritje IN ('Y', 'N')),  
    FOREIGN KEY (klient_id) REFERENCES klienti(klient_id));


Create table cmimi_parkimi (
    cmimi_id INT PRIMARY KEY,
    nr_pozicionit number(5),
    ora_start DATE, 
    ora_end DATE,
    cmimi_per_orar DECIMAL(10, 2),
    zona varchar2(5),
    FOREIGN KEY (nr_pozicionit) REFERENCES Pika_Parkimi(nr_pozicionit));


Create table Abonimet (
    abonim_id INT PRIMARY KEY,
    klient_id varchar2(25),
    nr_pozicionit number(5),
    lloj_abonimi VARCHAR2(20),
    numri_heresh INT, 
    data_start DATE,
    data_end DATE,
    cmimi_abonimi DECIMAL(10, 2),
    FOREIGN KEY (klient_id) REFERENCES Klienti(klient_id),
    FOREIGN KEY (NR_POZICIONIT) REFERENCES Pika_Parkimi(nr_pozicionit));


Create table Aktiviteti_Parkimit (
    aktivitet_id INT PRIMARY KEY,
    nr_pozicionit number(5),
    klient_id varchar2(25), 
    data_aktivitetit DATE,
    ora_start DATE,
    ora_end DATE,
    cmimi_total DECIMAL(10, 2),
    targa varchar2(10),
    FOREIGN KEY (nr_pozicionit) REFERENCES Pika_Parkimi(nr_pozicionit),
    FOREIGN KEY (klient_id) REFERENCES Klienti(klient_id),
    FOREIGN KEY (targa) REFERENCES mjete_te_regjistruara(targa),
    FOREIGN KEY (ora_start) REFERENCES Cmimi_parkimi(ora_start),
    FOREIGN KEY (ora_end) REFERENCES Cmimi_parkimi(ora_end));


Create table Bilanci_ditor (
    mbyllja_id INT PRIMARY KEY,
    ID_PUNONJESIT NUMBER(5),
    ZONA VARCHAR2(5),
    nr_pozicionit NUMBER(5),
    data DATE,
    gjendja_arkes DECIMAL(10, 2),
    FOREIGN KEY (ID_PUNONJESIT) REFERENCES Punonjes_parkimi(ID_PUNONJESIT),
    FOREIGN KEY (NR_POZICIONIT) REFERENCES Pika_Parkimi(NR_POZICIONIT));


Create table Shitjet (
    shitja_id INT PRIMARY KEY,
    aktivitet_id INT,
    data_shitjes DATE,
    cmimi DECIMAL(10, 2),
    anulimi NUMBER(1) DEFAULT 0, 
    FOREIGN KEY (aktivitet_id) REFERENCES Aktiviteti_Parkimit(aktivitet_id));


CREATE SEQUENCE seq_regjistro_shitjen
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;


CREATE OR REPLACE PROCEDURE regjistro_shitjen(
    p_aktivitet_id IN INT,
    p_data_shitjes IN DATE
) IS
    v_cmimi_total DECIMAL(10, 2);
BEGIN
    SELECT cmimi_total INTO v_cmimi_total
    FROM Aktiviteti_Parkimit
    WHERE aktivitet_id = p_aktivitet_id;
    INSERT INTO Shitjet (shitja_id, aktivitet_id, data_shitjes, cmimi, anulimi)
    VALUES (seq_regjistro_shitjen.nextval, p_aktivitet_id, p_data_shitjes, v_cmimi_total, 0);
    COMMIT;
END;


CREATE OR REPLACE PROCEDURE anulo_shitjen(shitja_id IN INT) IS
    v_cmimi DECIMAL(10, 2);
BEGIN
    SELECT cmimi INTO v_cmimi
    FROM Shitjet
    WHERE shitja_id = shitja_id;
    IF kontrollo_anulimin_shitjes(shitja_id) THEN
        UPDATE Shitjet
        SET anulimi = 1
        WHERE shitja_id = shitja_id;
        INSERT INTO Shitjet (aktivitet_id, data_shitjes, cmimi, anulimi)
        VALUES (shitja_id, SYSDATE, -v_cmimi, 1);
        COMMIT;
    ELSE
        RAISE_APPLICATION_ERROR(-20001, 'Shitja është tashmë e anuluar!');
    END IF;
END;


CREATE OR REPLACE FUNCTION kontrollo_anulimin_shitjes(shitja_id IN INT) RETURN BOOLEAN IS
    v_anulimi NUMBER(1);
BEGIN
    SELECT anulimi INTO v_anulimi
    FROM Shitjet
    WHERE shitja_id = shitja_id;
    IF v_anulimi = 1 THEN
        RETURN FALSE;  
    ELSE
        RETURN TRUE;   
    END IF;
END;


CREATE SEQUENCE seq_abonim_id
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;


CREATE SEQUENCE seq_aktivitet_id
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;
    
    
CREATE SEQUENCE seq_bilanci
START WITH 1
INCREMENT BY 1;


CREATE OR REPLACE PROCEDURE regjistro_abonim(
    p_klient_id IN VARCHAR2, 
    p_pika_id IN NUMBER, 
    p_lloj_abonimi IN VARCHAR2, 
    p_numri_heresh IN INT, 
    p_data_start IN DATE, 
    p_data_end IN DATE
) IS
    v_cmimi_per_orar DECIMAL(10, 2);
    v_cmimi_abonimi DECIMAL(10, 2);
BEGIN
    SELECT cmimi_per_orar INTO v_cmimi_per_orar
    FROM Cmimi_Parkimi
    WHERE nr_pozicionit = p_pika_id 
    AND ora_start <= p_data_start
    AND ora_end >= p_data_end;
    IF p_lloj_abonimi = 'Mujor' THEN
        v_cmimi_abonimi := v_cmimi_per_orar * 30; 
    ELSIF p_lloj_abonimi = 'Vjetor' THEN
        v_cmimi_abonimi := v_cmimi_per_orar * 12 * 30; 
    ELSE
        v_cmimi_abonimi := v_cmimi_per_orar * p_numri_heresh; 
    END IF;
    INSERT INTO Abonimet (abonim_id, klient_id, nr_pozicionit, lloj_abonimi, numri_heresh, data_start, data_end, cmimi_abonimi)
    VALUES (seq_abonim_id.nextval, p_klient_id, p_pika_id, p_lloj_abonimi, p_numri_heresh, p_data_start, p_data_end, v_cmimi_abonimi);
    COMMIT;
END;


CREATE OR REPLACE PROCEDURE llogarit_cmimin_total (
    p_klient_id IN VARCHAR2, 
    p_nr_pozicionit IN NUMBER, 
    p_ora_start IN DATE, 
    p_ora_end IN DATE,
    p_cmimi_total OUT DECIMAL
) IS
    v_cmimi_per_orar DECIMAL(10, 2);
    v_hours NUMBER;
    v_zbritje_perqindje DECIMAL(5, 2) := 0; 
    v_ka_zbritje CHAR(1);
BEGIN
    BEGIN
        SELECT 'Y' INTO v_ka_zbritje
        FROM karte_anetaresie
        WHERE klient_id = p_klient_id
        AND SYSDATE BETWEEN data_aktivizimit AND data_skadimit;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_ka_zbritje := 'N';
    END;
    IF v_ka_zbritje = 'Y' THEN
        BEGIN
            SELECT zbritje_perqindje
            INTO v_zbritje_perqindje
            FROM grup_klientesh
            WHERE klient_id = p_klient_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_zbritje_perqindje := 0; 
        END;
    END IF;
    v_hours := (p_ora_end - p_ora_start) * 24;
    SELECT CASE
               WHEN zona = 'A' THEN 6     
               WHEN zona = 'B' THEN 8     
               WHEN zona = 'C' THEN 10    
               ELSE 5                    
           END
    INTO v_cmimi_per_orar
    FROM Pika_Parkimi
    WHERE nr_pozicionit = p_nr_pozicionit;
    p_cmimi_total := v_cmimi_per_orar * v_hours;
    IF v_zbritje_perqindje > 0 THEN
        p_cmimi_total := p_cmimi_total - (p_cmimi_total * v_zbritje_perqindje / 100);
    END IF;
    DBMS_OUTPUT.PUT_LINE('Çmimi total për klientin ' || p_klient_id || ' është: ' || p_cmimi_total);
END;


CREATE OR REPLACE PROCEDURE regjistro_aktivitet_parking(
    p_klient_id IN VARCHAR2, 
    p_pika_id IN NUMBER, 
    p_targa IN VARCHAR2, 
    p_ora_start IN DATE, 
    p_ora_end IN DATE
) IS
    v_cmimi_total DECIMAL(10, 2);
BEGIN
    llogarit_cmimin_total(p_klient_id, p_pika_id, p_ora_start, p_ora_end, v_cmimi_total);
    INSERT INTO Aktiviteti_Parkimit (aktivitet_id, nr_pozicionit, klient_id, data_aktivitetit, ora_start, ora_end, cmimi_total)
    VALUES (seq_aktivitet_id.nextval, p_pika_id, p_klient_id, SYSDATE, p_ora_start, p_ora_end, v_cmimi_total);
    DBMS_OUTPUT.PUT_LINE('Çmimi total për klientin ' || p_klient_id || ' është: ' || v_cmimi_total);
END;


CREATE OR REPLACE TRIGGER update_bilanci_ditor 
AFTER INSERT ON Aktiviteti_Parkimit
FOR EACH ROW
DECLARE
    v_arka_punonjesit VARCHAR2(20);
    v_gjendja_arkes DECIMAL(10, 2);
BEGIN
    SELECT arka_punonjesit INTO v_arka_punonjesit
    FROM punonjes_parkimi
    WHERE id_punonjesit = (SELECT id_punonjesit 
                           FROM pika_parkimi 
                           WHERE nr_pozicionit = :NEW.nr_pozicionit);
    BEGIN
        SELECT gjendja_arkes INTO v_gjendja_arkes
        FROM Bilanci_ditor
        WHERE ID_PUNONJESIT = (SELECT id_punonjesit 
                               FROM pika_parkimi 
                               WHERE nr_pozicionit = :NEW.nr_pozicionit)
        AND ZONA = (SELECT zona FROM pika_parkimi WHERE nr_pozicionit = :NEW.nr_pozicionit)
        AND data = TRUNC(SYSDATE);  
        UPDATE Bilanci_ditor
        SET gjendja_arkes = v_gjendja_arkes + :NEW.cmimi_total
        WHERE ID_PUNONJESIT = (SELECT id_punonjesit 
                               FROM pika_parkimi 
                               WHERE nr_pozicionit = :NEW.nr_pozicionit)
        AND ZONA = (SELECT zona FROM pika_parkimi WHERE nr_pozicionit = :NEW.nr_pozicionit)
        AND data = TRUNC(SYSDATE);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            INSERT INTO Bilanci_ditor (mbyllja_id, ID_PUNONJESIT, ZONA, nr_pozicionit, data, gjendja_arkes)
            VALUES (seq_bilanci.nextval, 
                    (SELECT id_punonjesit 
                     FROM pika_parkimi 
                     WHERE nr_pozicionit = :NEW.nr_pozicionit), 
                    (SELECT zona FROM pika_parkimi WHERE nr_pozicionit = :NEW.nr_pozicionit),
                    :NEW.nr_pozicionit, TRUNC(SYSDATE), :NEW.cmimi_total);
    END;
END;


CREATE OR REPLACE TRIGGER mjeti_parkuar_nuk_lejohet
BEFORE INSERT ON Aktiviteti_Parkimit
FOR EACH ROW
DECLARE
    v_parkim_aktual NUMBER(1);
BEGIN
    SELECT COUNT(*) INTO v_parkim_aktual
    FROM Aktiviteti_Parkimit
    WHERE targa = :NEW.targa
    AND ora_end IS NULL;
    IF v_parkim_aktual > 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Mjeti është i parkuar tashmë në një pikë parkimi!');
    END IF;
END;




INSERT INTO punonjes_parkimi (emri_punonjesit, mbiemri_punonjesit, id_punonjesit, arka_punonjesit)
VALUES ('Arben', 'Dajti', 1, 'Arka 1');
INSERT INTO punonjes_parkimi (emri_punonjesit, mbiemri_punonjesit, id_punonjesit, arka_punonjesit)
VALUES ('Alba', 'Hoxha', 2, 'Arka 2');


INSERT INTO pika_parkimi (nr_pozicionit, zona, kati, id_punonjesit)
VALUES (1, 'A', 1, 1);
INSERT INTO pika_parkimi (nr_pozicionit, zona, kati, id_punonjesit)
VALUES (2, 'B', 2, 2);
INSERT INTO pika_parkimi (nr_pozicionit, zona, kati, id_punonjesit)
VALUES (3, 'C', 3, 1);


INSERT INTO klienti (emri, mbiemri, nr_kontakti, eMail, adresa, klient_id, karta_id, id_punonjesit, targa)
VALUES ('John', 'Doe', 1234567890, 'john.doe@email.com', 'Rruga 1', 'K12345', 101, 1, 'AA223');


INSERT INTO karte_anetaresie (karta_id, klient_id, data_aktivizimit, data_skadimit)
VALUES (101, 'K12345', TO_DATE('2025-01-01', 'YYYY-MM-DD'), TO_DATE('2026-01-01', 'YYYY-MM-DD'));


INSERT INTO mjete_te_regjistruara (klient_id, targa)
VALUES ('K12345', 'AA223');


INSERT INTO grup_klientesh (grup_id, klient_id, zbritje_perqindje, ka_zbritje)
VALUES (1, 'K12345', 10, 'Y');
