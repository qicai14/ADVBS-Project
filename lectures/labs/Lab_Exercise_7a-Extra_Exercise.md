<u>Lab Exercise 7a</u>

Q1

Add a ‘status’ column in PropertyForRent table, then create a stored
procedure to update the ‘status’ column to ‘unavailable’ for a
particular property when the stored procedure is called. The propertyNo
is given as parameter during procedure call such as below:

EXEC UPDATE_STATUS ‘PA14’;

Q2

Create an instead-of trigger, when user try to delete a property, call
the stored procedure in Q1 above to change the ‘status’ column to
‘unavailable’. Then output the message ‘The property can’t be deleted,
status changed to unavailable’.
