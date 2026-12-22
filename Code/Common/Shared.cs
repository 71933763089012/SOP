using System.Numerics;

namespace Common;

public abstract class ProbabilityDistribution
{
    protected readonly int Participants;
    protected Fraction[,] Fractions;

    protected ProbabilityDistribution(int participants)
    {
        Participants = participants;
        Fractions = new Fraction[Participants, Participants];
        Calculate();
    }

    protected abstract void Calculate();

    public Fraction this[int i, int j]
    {
        get
        {
            return Fractions[i, j];
        }
    }

    public override string ToString()
    {
        System.Text.StringBuilder sb = new();

        for (int j = 0; j < Participants; j++)
        {
            for (int i = 0; i < Participants; i++)
            {
                if (i > 0)
                    sb.Append("  ");

                sb.Append($"{this[i, j].Value * 100,6:F2}%");
            }

            if (j < Participants - 1)
                sb.AppendLine();
        }
        return sb.ToString();
    }

    protected void Check()
    {
        if (!Fraction.Confirm(Fractions))
            throw new ArgumentException("Not all axis adds up to 100%");
    }
}

public readonly struct Fraction
{
    private readonly BigInteger _denominator;

    public readonly BigInteger Numerator;

    public BigInteger Denominator => _denominator.IsZero ? BigInteger.One : _denominator;

    public double Value
    {
        get
        {
            if (Numerator.IsZero)
                return 0.0;

            // Very large numbers can't be made into double, therefore the same bits will be removed from each side until small enough.
            long bits = Math.Max(BigInteger.Abs(Numerator).GetBitLength(), Denominator.GetBitLength());
            int shift = (int)Math.Max(0, bits - 1000);
            return (double)(Numerator >> shift) / (double)(Denominator >> shift);
        }
    }

    /// <summary>
    /// The fraction 0/1.
    /// </summary>
    public static Fraction Zero() => new(0, 1);

    /// <summary>
    /// The fraction 1/1.
    /// </summary>
    public static Fraction One() => new(1, 1);

    public Fraction(long numerator, long denominator) : this(new BigInteger(numerator), new BigInteger(denominator)) { }

    public Fraction(BigInteger numerator, BigInteger denominator)
    {
        if (denominator.IsZero)
            throw new DivideByZeroException();

        if (denominator.Sign < 0)
        {
            numerator = -numerator;
            denominator = -denominator;
        }

        BigInteger gcd = Gcd(BigInteger.Abs(numerator), denominator);

        Numerator = numerator / gcd;
        _denominator = denominator / gcd;
    }

    // GreatestCommonDivisor
    private static BigInteger Gcd(BigInteger a, BigInteger b)
    {
        BigInteger gcd = BigInteger.GreatestCommonDivisor(a, b);
        return gcd.IsZero ? BigInteger.One : gcd;
    }

    public static Fraction operator +(Fraction left, Fraction right)
    {
        if (left.Numerator.IsZero)
            return right;
        if (right.Numerator.IsZero)
            return left;

        BigInteger gcd = Gcd(left.Denominator, right.Denominator);

        BigInteger numerator = left.Numerator * (right.Denominator / gcd) + right.Numerator * (left.Denominator / gcd);
        BigInteger denominator = left.Denominator * (right.Denominator / gcd);

        return new Fraction(numerator, denominator);
    }

    public static Fraction operator -(Fraction fraction) => new(-fraction.Numerator, fraction.Denominator);

    public static Fraction operator -(Fraction left, Fraction right)
    {
        if (left.Numerator.IsZero)
            return -right;
        if (right.Numerator.IsZero)
            return left;

        BigInteger gcd = Gcd(left.Denominator, right.Denominator);

        BigInteger numerator = left.Numerator * (right.Denominator / gcd) - right.Numerator * (left.Denominator / gcd);
        BigInteger denominator = left.Denominator * (right.Denominator / gcd);

        return new Fraction(numerator, denominator);
    }

    public static Fraction operator *(Fraction left, Fraction right)
    {
        if (left.Numerator.IsZero || right.Numerator.IsZero)
            return Zero();

        BigInteger gcd1 = Gcd(BigInteger.Abs(left.Numerator), right.Denominator);
        BigInteger gcd2 = Gcd(BigInteger.Abs(right.Numerator), left.Denominator);

        BigInteger numerator = (left.Numerator / gcd1) * (right.Numerator / gcd2);
        BigInteger denominator = (left.Denominator / gcd2) * (right.Denominator / gcd1);

        return new Fraction(numerator, denominator);
    }

    public static Fraction operator /(Fraction left, Fraction right)
    {
        if (right.Numerator.IsZero)
            throw new DivideByZeroException();
        if (left.Numerator.IsZero)
            return Zero();

        BigInteger gcd1 = Gcd(BigInteger.Abs(left.Numerator), BigInteger.Abs(right.Numerator));
        BigInteger gcd2 = Gcd(left.Denominator, right.Denominator);

        BigInteger numerator = (left.Numerator / gcd1) * (right.Denominator / gcd2);
        BigInteger denominator = (left.Denominator / gcd2) * (right.Numerator / gcd1);

        return new Fraction(numerator, denominator);
    }

    public override bool Equals(object? obj)
    {
        if ((obj == null) || !GetType().Equals(obj.GetType()))
        {
            return false;
        }
        else
        {
            Fraction f = (Fraction)obj;
            return Numerator == f.Numerator && Denominator == f.Denominator;
        }
    }
    public override int GetHashCode() => HashCode.Combine(Numerator, Denominator);

    public static bool operator ==(Fraction left, Fraction right) => left.Equals(right);
    public static bool operator ==(Fraction left, float right) => left.Value == right;
    public static bool operator ==(float left, Fraction right) => left == right.Value;

    public static bool operator !=(Fraction left, Fraction right) => !left.Equals(right);
    public static bool operator !=(Fraction left, float right) => left.Value != right;
    public static bool operator !=(float left, Fraction right) => left != right.Value;

    public static bool Confirm(Fraction[,] fractions)
    {
        int length = fractions.GetLength(0);

        Fraction[] horizontal = new Fraction[length];
        Fraction[] vertical = new Fraction[length];

        for (int i = 0; i < length; i++)
            for (int j = 0; j < length; j++)
            {
                horizontal[i] += fractions[i, j];
                vertical[j] += fractions[i, j];
            }

        foreach (Fraction fraction in horizontal)
            if (fraction != One())
                return false;
        foreach (Fraction fraction in vertical)
            if (fraction != One())
                return false;
        return true;
    }

    public override string ToString() => $"{Numerator}/{Denominator}";
}

public static class MyToolBox
{
    // Get number
    public static long GetNumber() => GetNumber("Please enter a number: ");


    public static long GetNumber(string ask) => GetNumber(ask, (_) => true);


    public static long GetNumber(Func<long, bool> checker) => GetNumber("Please enter a number: ", checker);

    public static long GetNumber(string ask, Func<long, bool> checker)
    {
        Console.Write(ask);
        string input = Console.ReadLine() ?? "";
        long n;
        while (!long.TryParse(input, out n) || !checker(n))
        {
            Console.Write("Invalid input. Please enter a valid number: ");
            input = Console.ReadLine() ?? "";
        }
        return n;
    }

    // Get bool
    public static bool GetBool() => GetBool("Please answer (Y/N): ");

    public static bool GetBool(string ask)
    {
        Console.Write(ask);
        string input = (Console.ReadLine() ?? "").ToLower();
        while (input != "y" && input != "n" && input != "yes" && input != "no")
        {
            Console.Write("Invalid input. Try again: ");
            input = (Console.ReadLine() ?? "").ToLower();
        }
        return input == "y" || input == "yes";
    }

    // Get pos
    public static (int, int)? GetPos() => GetPos("Please enter a coordinate in the format \"alpha,beta\": ");

    public static (int, int)? GetPos(string ask) => GetPos(ask, (_, _) => true);

    public static (int, int)? GetPos(Func<int, int, bool> checker) => GetPos("Please enter a coordinate in the format \"alpha,beta\": ", checker);

    public static (int, int)? GetPos(string ask, Func<int, int, bool> checker)
    {
        Console.Write(ask);
        string[] str;
        for (; ; )
        {
            str = (Console.ReadLine() ?? "").Split(",");
            if (str.Length == 1)
            {
                if (str[0] == "")
                    break;
                Console.Write("Please use ',' as a seperator: ");
                continue;
            }
            if (str.Length > 2)
            {
                Console.Write("Please only use one seperator: ");
                continue;
            }

            if (!int.TryParse(str[0].Trim(), out int alpha))
            {
                Console.Write("First input is not a number, please try again: ");
                continue;
            }
            if (!int.TryParse(str[1].Trim(), out int beta))
            {
                Console.Write("Second input is not a number, please try again: ");
                continue;
            }
            if (!checker(alpha, beta))
            {
                Console.Write("Invalid input, try again: ");
                continue;
            }
            return (alpha, beta);
        }
        return null;
    }

    // Get decimal number
    public static double GetDecimal(string ask) => GetDecimal(ask, (_) => true);

    public static double GetDecimal(string ask, Func<double, bool> checker)
    {
        Console.Write(ask);
        string input = Console.ReadLine() ?? "";
        double x;
        while (!double.TryParse(input.Trim().Replace(',', '.'), System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out x) || !checker(x))
        {
            Console.Write("Invalid input. Please enter a valid number: ");
            input = Console.ReadLine() ?? "";
        }
        return x;
    }

    // Get list of numbers
    public static List<long> GetNumbers(string ask, Func<long, bool> checker)
    {
        Console.Write(ask);
        for (; ; )
        {
            string[] str = (Console.ReadLine() ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
            List<long> numbers = [];
            bool valid = str.Length > 0;
            foreach (string s in str)
            {
                if (!long.TryParse(s, out long n) || !checker(n))
                {
                    valid = false;
                    break;
                }
                numbers.Add(n);
            }
            if (valid)
                return numbers;
            Console.Write("Invalid input. Please enter numbers separated by ',': ");
        }
    }
}