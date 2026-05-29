Create Database TpStored
go
Use TpStored
go


-- Dupla:
--João Vitor Lima Veceslau
--Rayssa Silva de Oliveira

create table cursos
(id_curso int identity not null,
 nome_curso varchar(100) not null,
 descricao varchar(200) not null,
 valor decimal(7,2),
 max_parcelas int,
 constraint pk_cursos primary key (id_curso)
 )

 INSERT INTO cursos (nome_curso, descricao, valor, max_parcelas) VALUES
('Desenvolvimento Web com HTML, CSS e JavaScript',
 'Curso voltado ao desenvolvimento de páginas e sistemas web responsivos.',
 1200.00, 6),

('Programação em C#',
 'Curso de programação orientada a objetos utilizando a linguagem C# e .NET.',
 1800.00, 8),

('Banco de Dados com SQL Server',
 'Modelagem, criação e manipulação de bancos de dados no MS SQL Server.',
 1500.00, 6),

('Desenvolvimento Mobile Android',
 'Criação de aplicativos Android utilizando Kotlin e Android Studio.',
 2200.00, 10),

('Redes de Computadores',
 'Fundamentos de redes, protocolos, cabeamento e configuração de dispositivos.',
 1400.00, 5),

('Segurança da Informação',
 'Princípios de segurança digital, criptografia e proteção de sistemas.',
 2100.00, 8),

('Python para Ciência de Dados',
 'Curso de programação Python aplicado à análise e manipulação de dados.',
 2500.00, 10),

('Inteligência Artificial e Machine Learning',
 'Introdução aos conceitos de IA, aprendizado de máquina e aplicações práticas.',
 3200.00, 12),

('Administração de Sistemas Linux',
 'Instalação, configuração e administração de servidores Linux.',
 1700.00, 6),

('Desenvolvimento de Jogos Digitais',
 'Criação de jogos digitais utilizando motores gráficos e lógica de programação.',
 2800.00, 12);

go

Create table Matricula
(id_matricula int not null,
 cpf char(11) not null,
 nome varchar(50) not null,
 genero char(1) not null,
 email varchar(100) not null,
 id_curso int not null,
 dt_matricula date,
 parcelas int,
 status int,
 constraint pk_matricula primary key(id_matricula),
 constraint fk_matricula_curso foreign key(id_curso)
            references cursos(id_curso)
)
go


create table mensalidades
(id_mensalidade int identity,
 id_matricula int not null,
 parcela int not null,
 dt_vencimento date not null,
 valor decimal(7,2) not null,
 dt_pagto date null,
 status int not null,
 constraint pk_mensalidades primary key(id_mensalidade),
 constraint fk_mensalidade_matricula foreign key(id_matricula) references matricula(id_matricula)
 )
go



CREATE PROCEDURE sp_InsereMatricula
    @id_matricula INT,
    @cpf CHAR(11),
    @nome VARCHAR(50),
    @genero CHAR(1),
    @email VARCHAR(100),
    @id_curso INT,
    @parcelas INT,
	@status INT
AS
BEGIN

    -- Variáveis
    DECLARE @max_parcelas_curso INT;
    DECLARE @valor_curso DECIMAL(7,2);
    DECLARE @parcelas_final INT;
    DECLARE @valor_parcela DECIMAL(7,2);
    DECLARE @dt_vencimento DATE;
    DECLARE @i INT = 1;
    DECLARE @cpf_limpo CHAR(11);

    --  Limpeza do CPF 
    SET @cpf_limpo = REPLACE(REPLACE(REPLACE(@cpf, '.', ''), '-', ''), ' ', '');

    --  Validar se o CPF já existe
    IF EXISTS (SELECT 1 FROM Matricula WHERE cpf = @cpf_limpo)
    BEGIN
         PRINT 'CPF já cadastrado em outra matricula';
        RETURN;
    END

    --  definir o max_parcelas_curso (usando CASE ppq o if ia ficar todo ferrado)
    SELECT @valor_curso = valor FROM cursos WHERE id_curso = @id_curso;

    IF @valor_curso IS NULL
    BEGIN
        PRINT 'Curso não encontrado';
        RETURN;
    END

    SET @max_parcelas_curso = CASE 
		WHEN @id_curso IN (1, 3, 9) THEN 6  -- Dev Web, SQL Server, Linux
		WHEN @id_curso IN (2, 6)    THEN 8  -- C#, Segurança
		WHEN @id_curso IN (4, 7)    THEN 10 -- Mobile, Python
		WHEN @id_curso IN (8, 10)   THEN 12 -- IA, Jogos
		WHEN @id_curso = 5          THEN 5  -- Redes
    ELSE 0 
    END;
       IF @max_parcelas_curso <= 0
    BEGIN
         SET @max_parcelas_curso = 1
    END

    --  Tratamento de Parcelas 
    SET @parcelas_final = CASE
              WHEN @parcelas < 0 THEN 1
                            WHEN @parcelas > @max_parcelas_curso THEN @max_parcelas_curso
                            ELSE @parcelas
                          END;

    --  Ajustar o gênero 
    SET @genero = UPPER(@genero);
    IF @genero NOT IN ('M', 'F', 'O','N')
    BEGIN
        SET @genero = 'N';
    END

	-- Botar o status sempre 1
	IF @status <> 1
	BEGIN
	  SET @status = 1;
	END

    --  Inserir na tabela Matricula
    INSERT INTO Matricula (id_matricula, cpf, nome, genero, email, id_curso, dt_matricula, parcelas, status)
    VALUES (
        @id_matricula, 
        @cpf_limpo, 
        UPPER(TRIM(@nome)), 
        @genero, 
        LOWER(@email), 
        @id_curso, 
        GETDATE(), 
        @parcelas_final, 
        1
    );

    --  Calcular valor da parcela para as mensalidades
    SET @valor_parcela = @valor_curso / @parcelas_final;

    --  Geração das Mensalidades
    WHILE @i <= @parcelas_final
    BEGIN
        SET @dt_vencimento = DATEADD(month, @i - 1, GETDATE()); -- Vencimento a partir da data atual

        INSERT INTO mensalidades (id_matricula, parcela, dt_vencimento, valor, dt_pagto, status)
        VALUES (@id_matricula, @i, @dt_vencimento, @valor_parcela, NULL, 1);

        SET @i = @i + 1;
    END
END;

-- testes 
GO
sp_InsereMatricula @id_matricula = 1, @cpf = '11122233344', @nome = 'Rayssa Silva', @genero = 'f', @email = 'aluno1@email.com', @id_curso = 1, @parcelas = 3, @status = 0;
GO
sp_InsereMatricula @id_matricula = 2, @cpf = '555.666.777-88', @nome = 'VENCY', @genero = 'M', @email = 'vency@EMAIL.COM', @id_curso = 2, @parcelas = 5, @status = 8;

GO
sp_InsereMatricula @id_matricula = 3, @cpf = '99988877766', @nome = 'Jonas João Vitor', @genero = 'O', @email = 'jonas@email.com', @id_curso = 3, @parcelas = -5, @status = NULL;
-- Teste
select * from Matricula
select * from mensalidades

GO

CREATE PROCEDURE sp_CancelaMatricula
    @id_matricula INT,
    @dt_cancelamento DATE
AS
BEGIN

    -- Atualizar o status da matrícula para 0 (cancelada)
    UPDATE Matricula
    SET status = 0
    WHERE id_matricula = @id_matricula;

    -- Atualizar o status das mensalidades não pagas para 0 (cancelada)
    UPDATE mensalidades
    SET status = 0
    WHERE id_matricula = @id_matricula
      AND dt_pagto IS NULL;
END;

-- teste 
GO
sp_CancelaMatricula @id_matricula = 1, @dt_cancelamento = GETDATE();


GO

CREATE PROCEDURE sp_exibeMatricula
    @cpf CHAR(11)
AS
BEGIN

    SELECT
        M.nome AS NomeAluno,
        C.nome_curso AS NomeCurso,
        M.dt_matricula AS DataMatricula,
        C.valor AS ValorCurso
    FROM Matricula AS M
    INNER JOIN cursos AS C
        ON M.id_curso = C.id_curso
    WHERE M.cpf = @cpf;
END;

-- teste 
GO 
sp_exibeMatricula @cpf = '11122233344';
