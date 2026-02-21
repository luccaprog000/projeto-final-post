/* Modelo Conceitual (Entidades Principais)
Entidades:

Escola

Quesito

Jurado

Nota

Resultado_Quesito

Resultado_Escola */

CREATE TABLE escolas (
    id_escola SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE quesitos (
    id_quesito SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE jurados (
    id_jurado SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    identificacao VARCHAR(50) NOT NULL UNIQUE,
    id_quesito INTEGER NOT NULL,
    CONSTRAINT fk_jurado_quesito
        FOREIGN KEY (id_quesito)
        REFERENCES quesitos(id_quesito)
);

CREATE TABLE notas (
    id_nota SERIAL PRIMARY KEY,
    id_escola INTEGER NOT NULL,
    id_quesito INTEGER NOT NULL,
    id_jurado INTEGER NOT NULL,
    nota NUMERIC(3,1) NOT NULL CHECK (nota BETWEEN 9.0 AND 10.0),
    data_lancamento TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_nota_escola
        FOREIGN KEY (id_escola)
        REFERENCES escolas(id_escola),

    CONSTRAINT fk_nota_quesito
        FOREIGN KEY (id_quesito)
        REFERENCES quesitos(id_quesito),

    CONSTRAINT fk_nota_jurado
        FOREIGN KEY (id_jurado)
        REFERENCES jurados(id_jurado),

    CONSTRAINT unique_nota_jurado
        UNIQUE (id_escola, id_quesito, id_jurado)
);

CREATE TABLE resultado_quesito (
    id_resultado SERIAL PRIMARY KEY,
    id_escola INTEGER NOT NULL,
    id_quesito INTEGER NOT NULL,
    menor_nota NUMERIC(3,1),
    media_final NUMERIC(5,3),

    CONSTRAINT fk_resultado_escola
        FOREIGN KEY (id_escola)
        REFERENCES escolas(id_escola),

    CONSTRAINT fk_resultado_quesito
        FOREIGN KEY (id_quesito)
        REFERENCES quesitos(id_quesito),

    UNIQUE (id_escola, id_quesito)
);

/* RELATÓRIOS E AUTOMAÇÃO

Identifica a menor nota

Descarta

Calcula média das 4 maiores

Armazena na tabela resultado_quesito */


CREATE OR REPLACE FUNCTION apurar_quesito(
    p_id_escola INTEGER,
    p_id_quesito INTEGER
)
RETURNS VOID AS
$$
DECLARE
    v_menor NUMERIC(3,1);
    v_media NUMERIC(5,3);
BEGIN

    -- menor nota
    SELECT MIN(nota)
    INTO v_menor
    FROM notas
    WHERE id_escola = p_id_escola
      AND id_quesito = p_id_quesito;

    -- média das 4 maiores
    SELECT AVG(nota)
    INTO v_media
    FROM (
        SELECT nota
        FROM notas
        WHERE id_escola = p_id_escola
          AND id_quesito = p_id_quesito
        ORDER BY nota DESC
        LIMIT 4
    ) sub;

    -- inserir ou atualizar resultado
    INSERT INTO resultado_quesito (
        id_escola,
        id_quesito,
        menor_nota,
        media_final
    )
    VALUES (
        p_id_escola,
        p_id_quesito,
        v_menor,
        v_media
    )
    ON CONFLICT (id_escola, id_quesito)
    DO UPDATE SET
        menor_nota = EXCLUDED.menor_nota,
        media_final = EXCLUDED.media_final;

END;
$$ LANGUAGE plpgsql;


/*  EXIBIÇÃO DOS RESULTADOS */


/* 1 notas individuais */

CREATE OR REPLACE VIEW vw_notas_detalhadas AS
SELECT
    e.nome AS escola,
    q.nome AS quesito,
    j.nome AS jurado,
    n.nota,
    n.data_lancamento
FROM notas n
JOIN escolas e ON e.id_escola = n.id_escola
JOIN quesitos q ON q.id_quesito = n.id_quesito
JOIN jurados j ON j.id_jurado = n.id_jurado;

/* 2 Resultado por Quesito */

CREATE OR REPLACE VIEW vw_resultado_quesito AS
SELECT
    e.nome AS escola,
    q.nome AS quesito,
    r.menor_nota,
    r.media_final
FROM resultado_quesito r
JOIN escolas e ON e.id_escola = r.id_escola
JOIN quesitos q ON q.id_quesito = r.id_quesito;

/* 3 Pontuação Total da Escola */

CREATE OR REPLACE VIEW vw_resultado_final AS
SELECT
    e.nome AS escola,
    SUM(r.media_final) AS pontuacao_total
FROM resultado_quesito r
JOIN escolas e ON e.id_escola = r.id_escola
GROUP BY e.nome
ORDER BY pontuacao_total DESC;