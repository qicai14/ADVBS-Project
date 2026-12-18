**Tutorial**

**Transaction Management**

1\) To ensure integrity of the data, we require that the database system
maintain the **ACID** properties of the transactions. Explain these
properties briefly.

2\) Refer to the transactions below, identify the problem and elaborate
the problem that occur.

| **Time** | **Transaction A** | **Transaction B** | **X=300** |
|:--------:|-------------------|-------------------|-----------|
|    t1    | Begin trans       |                   | 300       |
|    t2    | Read (X)          |                   | 300       |
|    t3    | X = X - 50        |                   | 300       |
|    t4    | Write (X)         | Begin trans       | 250       |
|    t5    | ….                | Read (X)          | 250       |
|    t6    | ABORT             | X = X +100        | 300       |
|    t7    |                   | Write (X)         | 350       |
|    t8    |                   | Commit            | 350       |
|    t9    |                   |                   |           |
|          |                   |                   |           |

3\) Referring to question 2, solve the problem found by applying (2PL)
locking technique.
