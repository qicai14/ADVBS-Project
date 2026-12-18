<u>Lab Exercise 7</u>

Q1

Create an after-trigger,

during an attempt to insert a new property into PropertyForRent table,

if the rent is more than 1000, print message 'rent must not exceed 1000'

then rollback the insert action

<span class="mark">refer to Lab 6 Q3</span>

Q2

Create a new PropertyAudit table, write an after-trigger, during an
attempt to insert / delete a row from PropertyForRent table, save the
inserted / deleted row(s) to the PropertyForRentAudit table

<span class="mark">refer to Lab 6 Q8</span>

Q3

Create an after-trigger,

during an attempt to delete a client, copy the deleted row(s) into a

new archive table called ClientArchive
