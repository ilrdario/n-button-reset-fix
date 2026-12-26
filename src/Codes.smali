.class public final Lnbutton/resetfix/Codes;
.super Ljava/lang/Object;
.source "Codes.java"

# Prints "codes <service> <getNBtn1> <getNBtn2> <setNBtn1> <setNBtn2>" from this firmware's own classes.
# Reads only; exits 1 when one is missing.

.method private static num(Ljava/lang/Class;Ljava/lang/String;)I
    .registers 5
    const-string v0, "TRANSACTION_"
    invoke-virtual {v0, p1}, Ljava/lang/String;->concat(Ljava/lang/String;)Ljava/lang/String;
    move-result-object v0
    invoke-virtual {p0, v0}, Ljava/lang/Class;->getDeclaredField(Ljava/lang/String;)Ljava/lang/reflect/Field;
    move-result-object v0
    const/4 v1, 0x1
    invoke-virtual {v0, v1}, Ljava/lang/reflect/Field;->setAccessible(Z)V
    const/4 v1, 0x0
    invoke-virtual {v0, v1}, Ljava/lang/reflect/Field;->getInt(Ljava/lang/Object;)I
    move-result v0
    return v0
.end method

.method public static main([Ljava/lang/String;)V
    .registers 7
    :try_start
    const-string v0, "com.hkmc.device.EngineeringMode"
    invoke-static {v0}, Ljava/lang/Class;->forName(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v0
    const-string v1, "ENGNEERINGMODE_SERVICE"
    invoke-virtual {v0, v1}, Ljava/lang/Class;->getField(Ljava/lang/String;)Ljava/lang/reflect/Field;
    move-result-object v0
    const/4 v1, 0x0
    invoke-virtual {v0, v1}, Ljava/lang/reflect/Field;->get(Ljava/lang/Object;)Ljava/lang/Object;
    move-result-object v0
    new-instance v2, Ljava/lang/StringBuilder;
    const-string v1, "codes "
    invoke-direct {v2, v1}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V
    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/Object;)Ljava/lang/StringBuilder;
    const-string v0, "com.hkmc.device.IEngineeringMode$Stub"
    invoke-static {v0}, Ljava/lang/Class;->forName(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v3
    const-string v4, " "
    const-string v0, "getNBtn1"
    invoke-static {v3, v0}, Lnbutton/resetfix/Codes;->num(Ljava/lang/Class;Ljava/lang/String;)I
    move-result v0
    invoke-virtual {v2, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    const-string v0, "getNBtn2"
    invoke-static {v3, v0}, Lnbutton/resetfix/Codes;->num(Ljava/lang/Class;Ljava/lang/String;)I
    move-result v0
    invoke-virtual {v2, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    const-string v0, "setNBtn1"
    invoke-static {v3, v0}, Lnbutton/resetfix/Codes;->num(Ljava/lang/Class;Ljava/lang/String;)I
    move-result v0
    invoke-virtual {v2, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    const-string v0, "setNBtn2"
    invoke-static {v3, v0}, Lnbutton/resetfix/Codes;->num(Ljava/lang/Class;Ljava/lang/String;)I
    move-result v0
    invoke-virtual {v2, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    sget-object v0, Ljava/lang/System;->out:Ljava/io/PrintStream;
    invoke-virtual {v0, v2}, Ljava/io/PrintStream;->println(Ljava/lang/Object;)V
    const/4 v0, 0x0
    invoke-static {v0}, Ljava/lang/System;->exit(I)V
    :try_end
    .catch Ljava/lang/Throwable; {:try_start .. :try_end} :bad
    return-void
    :bad
    move-exception v0
    sget-object v1, Ljava/lang/System;->err:Ljava/io/PrintStream;
    invoke-virtual {v1, v0}, Ljava/io/PrintStream;->println(Ljava/lang/Object;)V
    const/4 v0, 0x1
    invoke-static {v0}, Ljava/lang/System;->exit(I)V
    return-void
.end method
